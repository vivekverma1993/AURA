import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

/// Deterministic seeded RNG (SplitMix64) so a spec always renders identically at any resolution.
struct SeededRNG: RandomNumberGenerator {
    var state: UInt64
    init(seed: Int) { state = UInt64(bitPattern: Int64(seed)) &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> CGFloat { CGFloat(Double(next() >> 11) / Double(1 << 53)) }
    mutating func range(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * unit() }
}

enum WallpaperRenderer {
    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        #if WIDGET_EXTENSION
        // Widget processes are jetsam-sensitive — keep the cache small.
        c.countLimit = 24; c.totalCostLimit = 28 * 1024 * 1024
        #else
        c.countLimit = 120; c.totalCostLimit = 96 * 1024 * 1024
        #endif
        return c
    }()

    /// Photo lookup, overridable in tests.
    nonisolated(unsafe) static var photoLoader: (String) -> UIImage? = { SharedStore.loadImage(named: $0) }

    /// Stable across launches (unlike `hashValue`) — keyed on visual recipe fields.
    private static func cacheKey(_ spec: WallpaperSpec, pixelSize: CGSize) -> NSString {
        let colors = spec.colors.joined(separator: ",")
        let overlay = "\(spec.overlay.enabled)-\(spec.overlay.colorHex)-\(spec.overlay.opacity)-\(spec.overlay.direction.rawValue)"
        return "\(spec.style.rawValue)|\(spec.seed)|\(colors)|\(spec.angle)|\(spec.complexity)|\(spec.noise)|\(spec.blur)|\(spec.brightness)|\(spec.contrast)|\(spec.saturation)|\(overlay)|\(spec.photoFile ?? "")|\(spec.zoom)|\(spec.offsetX)|\(spec.offsetY)|\(Int(pixelSize.width))x\(Int(pixelSize.height))" as NSString
    }

    // MARK: Public API
    /// Renders `spec` at an exact pixel size (scale 1).
    static func render(_ spec: WallpaperSpec, pixelSize: CGSize) -> UIImage {
        autoreleasepool {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = true
            let base = UIGraphicsImageRenderer(size: pixelSize, format: format).image { rc in
                paint(spec, in: rc.cgContext, size: pixelSize)
            }
            return postProcess(base, spec: spec, size: pixelSize)
        }
    }

    /// Cached render, used for thumbnails and previews.
    static func cached(_ spec: WallpaperSpec, pixelSize: CGSize) -> UIImage {
        let key = cacheKey(spec, pixelSize: pixelSize)
        if let hit = cache.object(forKey: key) { return hit }
        let img = render(spec, pixelSize: pixelSize)
        cache.setObject(img, forKey: key, cost: Int(pixelSize.width * pixelSize.height * 4))
        return img
    }

    static func peek(_ spec: WallpaperSpec, pixelSize: CGSize) -> UIImage? {
        cache.object(forKey: cacheKey(spec, pixelSize: pixelSize))
    }

    static func thumbnail(_ spec: WallpaperSpec, width: CGFloat = 270) -> UIImage {
        cached(spec, pixelSize: CGSize(width: width, height: (width * 2.1666).rounded()))
    }

    static func clearCache() { cache.removeAllObjects() }

    // MARK: Post processing (Core Image)
    private static func postProcess(_ image: UIImage, spec: WallpaperSpec, size: CGSize) -> UIImage {
        let needsColor = spec.brightness != 0 || spec.contrast != 1 || spec.saturation != 1
        let needsAnything = needsColor || spec.blur > 0 || spec.noise > 0 || spec.overlay.enabled
        guard needsAnything, var ci = CIImage(image: image) else { return image }
        let extent = ci.extent

        if spec.blur > 0 {
            let f = CIFilter.gaussianBlur()
            f.inputImage = ci.clampedToExtent()
            f.radius = Float(spec.blur * Double(size.width) / 390.0)
            if let out = f.outputImage { ci = out.cropped(to: extent) }
        }
        if needsColor {
            let f = CIFilter.colorControls()
            f.inputImage = ci
            f.brightness = Float(spec.brightness)
            f.contrast = Float(spec.contrast)
            f.saturation = Float(spec.saturation)
            if let out = f.outputImage { ci = out }
        }
        if spec.overlay.enabled, spec.overlay.opacity > 0 {
            let overlay = UIGraphicsImageRenderer(size: size, format: opaqueFormat(false)).image { rc in
                drawOverlay(spec.overlay, in: rc.cgContext, size: size)
            }
            if let o = CIImage(image: overlay) { ci = o.composited(over: ci) }
        }
        if spec.noise > 0 {
            let gen = CIFilter.randomGenerator()
            if let noise = gen.outputImage?.cropped(to: extent) {
                let m = CIFilter.colorMatrix()
                m.inputImage = noise
                let a = CGFloat(spec.noise) * 0.35
                m.rVector = CIVector(x: 1, y: 0, z: 0, w: 0)
                m.gVector = CIVector(x: 1, y: 0, z: 0, w: 0)
                m.bVector = CIVector(x: 1, y: 0, z: 0, w: 0)
                m.aVector = CIVector(x: 0, y: 0, z: 0, w: 0)
                m.biasVector = CIVector(x: 0, y: 0, z: 0, w: a)
                if let grain = m.outputImage { ci = grain.composited(over: ci) }
            }
        }
        guard let cg = ciContext.createCGImage(ci, from: extent) else { return image }
        return UIImage(cgImage: cg, scale: 1, orientation: .up)
    }

    private static func opaqueFormat(_ opaque: Bool) -> UIGraphicsImageRendererFormat {
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = opaque; return f
    }

    private static func drawOverlay(_ o: OverlaySpec, in ctx: CGContext, size: CGSize) {
        let c = UIColor(hex: o.colorHex)
        let space = CGColorSpaceCreateDeviceRGB()
        switch o.direction {
        case .bottom, .top:
            let g = CGGradient(colorsSpace: space, colors: [c.withAlphaComponent(0).cgColor, c.withAlphaComponent(o.opacity).cgColor] as CFArray, locations: [0, 1])!
            let (a, b) = o.direction == .bottom ? (CGPoint(x: 0, y: size.height * 0.35), CGPoint(x: 0, y: size.height))
                                                : (CGPoint(x: 0, y: size.height * 0.65), CGPoint(x: 0, y: 0))
            ctx.drawLinearGradient(g, start: a, end: b, options: [.drawsBeforeStartLocation])
        case .radial:
            let g = CGGradient(colorsSpace: space, colors: [c.withAlphaComponent(0).cgColor, c.withAlphaComponent(o.opacity).cgColor] as CFArray, locations: [0, 1])!
            ctx.drawRadialGradient(g, startCenter: CGPoint(x: size.width / 2, y: size.height / 2), startRadius: size.width * 0.3,
                                   endCenter: CGPoint(x: size.width / 2, y: size.height / 2), endRadius: size.height * 0.7, options: [.drawsAfterEndLocation])
        }
    }

    // MARK: Painting
    private static func paint(_ s: WallpaperSpec, in ctx: CGContext, size: CGSize) {
        var rng = SeededRNG(seed: s.seed)
        let p = Painter(ctx: ctx, size: size, spec: s)
        switch s.style {
        case .linear: p.linear()
        case .mesh: p.mesh(&rng)
        case .aurora: p.aurora(&rng)
        case .space: p.space(&rng)
        case .synthwave: p.synthwave(&rng)
        case .triangles: p.triangles(&rng)
        case .circles: p.circles(&rng)
        case .waves: p.waves(&rng)
        case .rings: p.rings(&rng)
        case .glass: p.glass(&rng)
        case .minimal: p.minimal(&rng)
        case .glow: p.glow()
        case .mountains: p.mountains(&rng)
        case .skyline: p.skyline(&rng)
        case .hexGrid: p.hexGrid(&rng)
        case .retroArcs: p.retroArcs(&rng)
        case .photo: p.photo()
        }
    }

    private struct Painter {
        let ctx: CGContext
        let size: CGSize
        let spec: WallpaperSpec
        var w: CGFloat { size.width }
        var h: CGFloat { size.height }
        let space = CGColorSpaceCreateDeviceRGB()

        func c(_ i: Int, _ a: CGFloat = 1) -> UIColor { UIColor(hex: spec.color(i)).withAlphaComponent(a) }
        var cx: CGFloat { CGFloat(spec.complexity) }

        func fillAll(_ color: UIColor) { ctx.setFillColor(color.cgColor); ctx.fill(CGRect(origin: .zero, size: size)) }

        func linearGradient(_ colors: [UIColor], from: CGPoint, to: CGPoint, locations: [CGFloat]? = nil, in rect: CGRect? = nil) {
            let locs: [CGFloat] = locations ?? colors.indices.map { colors.count == 1 ? 0 : CGFloat($0) / CGFloat(colors.count - 1) }
            guard let g = CGGradient(colorsSpace: space, colors: colors.map(\.cgColor) as CFArray, locations: locs) else { return }
            ctx.saveGState()
            if let rect { ctx.clip(to: rect) }
            ctx.drawLinearGradient(g, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            ctx.restoreGState()
        }

        func angled(_ colors: [UIColor], angle: Double) {
            let rad = angle * .pi / 180
            let dx = CGFloat(sin(rad)), dy = -CGFloat(cos(rad))
            let len = abs(w * dx) + abs(h * dy)
            let center = CGPoint(x: w / 2, y: h / 2)
            linearGradient(colors, from: CGPoint(x: center.x - dx * len / 2, y: center.y - dy * len / 2),
                           to: CGPoint(x: center.x + dx * len / 2, y: center.y + dy * len / 2))
        }

        func blob(at p: CGPoint, radius: CGFloat, color: UIColor, alpha: CGFloat = 1) {
            let g = CGGradient(colorsSpace: space, colors: [color.withAlphaComponent(alpha).cgColor, color.withAlphaComponent(alpha * 0.45).cgColor, color.withAlphaComponent(0).cgColor] as CFArray, locations: [0, 0.45, 1])!
            ctx.drawRadialGradient(g, startCenter: p, startRadius: 0, endCenter: p, endRadius: radius, options: [])
        }

        func glowDot(at p: CGPoint, radius: CGFloat, color: UIColor) {
            blob(at: p, radius: radius * 4, color: color, alpha: 0.5)
            ctx.setFillColor(UIColor.white.mixed(with: color, 0.25).cgColor)
            ctx.fillEllipse(in: CGRect(x: p.x - radius, y: p.y - radius, width: radius * 2, height: radius * 2))
        }

        // MARK: styles
        func linear() { angled((0..<max(2, spec.colors.count)).map { c($0) }, angle: spec.angle) }

        func mesh(_ rng: inout SeededRNG) {
            angled([c(0), c(1)], angle: spec.angle)
            let n = 4 + Int(cx * 6)
            for i in 0..<n {
                blob(at: CGPoint(x: rng.range(-0.1, 1.1) * w, y: rng.range(-0.1, 1.1) * h),
                     radius: rng.range(0.45, 0.95) * h * 0.6, color: c(i + 2), alpha: 0.85)
            }
        }

        func aurora(_ rng: inout SeededRNG) {
            angled([c(0), c(1)], angle: 180)
            let bands = 2 + Int(cx * 3)
            let slices = 140
            for b in 0..<bands {
                let color = c(b + 2)
                let baseY = h * rng.range(0.25, 0.65)
                let amp = h * rng.range(0.04, 0.12)
                let freq = rng.range(1.2, 3.2)
                let phase = rng.range(0, .pi * 2)
                let thick = h * rng.range(0.16, 0.3)
                for i in 0..<slices {
                    let t = CGFloat(i) / CGFloat(slices)
                    let y = baseY + sin(t * freq * .pi * 2 + phase) * amp + sin(t * freq * 2.3 * .pi + phase) * amp * 0.4
                    let rect = CGRect(x: t * w, y: y - thick, width: w / CGFloat(slices) + 1.5, height: thick * 2)
                    linearGradient([color.withAlphaComponent(0), color.withAlphaComponent(0.55), color.withAlphaComponent(0)],
                                   from: CGPoint(x: 0, y: rect.minY), to: CGPoint(x: 0, y: rect.maxY), in: rect)
                }
            }
        }

        func stars(_ rng: inout SeededRNG, count: Int, tint: UIColor) {
            for _ in 0..<count {
                let p = CGPoint(x: rng.unit() * w, y: rng.unit() * h)
                let r = rng.range(0.4, 1.6) * w / 390
                let a = rng.range(0.25, 1)
                ctx.setFillColor(UIColor.white.mixed(with: tint, rng.unit() * 0.4).withAlphaComponent(a).cgColor)
                ctx.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
                if r > 1.35 * w / 390 { blob(at: p, radius: r * 6, color: tint, alpha: 0.35) }
            }
        }

        func space(_ rng: inout SeededRNG) {
            angled([c(0), c(1)], angle: 180)
            let n = 3 + Int(cx * 4)
            for i in 0..<n {
                blob(at: CGPoint(x: rng.unit() * w, y: rng.unit() * h), radius: rng.range(0.3, 0.7) * h * 0.55, color: c(i + 2), alpha: 0.38)
            }
            stars(&rng, count: 140 + Int(cx * 420), tint: c(2))
            // planet
            let r = w * rng.range(0.18, 0.34)
            let center = CGPoint(x: w * rng.range(0.2, 0.85), y: h * rng.range(0.62, 0.86))
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)); ctx.clip()
            let g = CGGradient(colorsSpace: space, colors: [c(3).mixed(with: .white, 0.25).cgColor, c(3).cgColor, c(0).mixed(with: .black, 0.6).cgColor] as CFArray, locations: [0, 0.5, 1])!
            ctx.drawRadialGradient(g, startCenter: CGPoint(x: center.x - r * 0.4, y: center.y - r * 0.4), startRadius: 0, endCenter: center, endRadius: r * 1.25, options: [.drawsAfterEndLocation])
            ctx.restoreGState()
            blob(at: center, radius: r * 1.7, color: c(3), alpha: 0.18)
        }

        func synthwave(_ rng: inout SeededRNG) {
            let horizon = h * 0.62
            linearGradient([c(0), c(1), c(2)], from: .zero, to: CGPoint(x: 0, y: horizon), locations: [0, 0.65, 1])
            stars(&rng, count: 70, tint: c(3))
            // sun
            let r = w * 0.30, center = CGPoint(x: w / 2, y: horizon - r * 0.55)
            ctx.saveGState()
            ctx.addEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)); ctx.clip()
            linearGradient([c(4), c(3)], from: CGPoint(x: 0, y: center.y - r), to: CGPoint(x: 0, y: center.y + r))
            // stripes cut out
            ctx.setBlendMode(.clear)
            var y = center.y + r * 0.05
            var th = r * 0.04
            while y < center.y + r { ctx.fill(CGRect(x: 0, y: y, width: w, height: th)); y += th * 3.1; th += r * 0.012 }
            ctx.restoreGState()
            blob(at: center, radius: r * 2.2, color: c(3), alpha: 0.28)
            // ground
            ctx.setFillColor(c(0).mixed(with: .black, 0.5).cgColor)
            ctx.fill(CGRect(x: 0, y: horizon, width: w, height: h - horizon))
            // grid
            ctx.setStrokeColor(c(3, 0.9).cgColor)
            ctx.setLineWidth(max(1, w / 280))
            let vp = CGPoint(x: w / 2, y: horizon)
            for i in -14...14 {
                ctx.move(to: vp); ctx.addLine(to: CGPoint(x: w / 2 + CGFloat(i) * w * 0.36, y: h)); ctx.strokePath()
            }
            var k: CGFloat = 1
            var y2 = horizon
            while y2 < h { y2 = horizon + (h - horizon) * pow(k / 12, 2.1); ctx.move(to: CGPoint(x: 0, y: y2)); ctx.addLine(to: CGPoint(x: w, y: y2)); ctx.strokePath(); k += 1 }
            linearGradient([c(3, 0.6), c(3, 0)], from: CGPoint(x: 0, y: horizon), to: CGPoint(x: 0, y: horizon + h * 0.08))
        }

        func triangles(_ rng: inout SeededRNG) {
            fillAll(c(0))
            let cols = 5 + Int(cx * 7)
            let cw = w / CGFloat(cols)
            let rows = Int(ceil(h / cw)) + 1
            var pts: [[CGPoint]] = []
            for r in 0...rows {
                var row: [CGPoint] = []
                for cI in 0...cols {
                    let edge = r == 0 || r == rows || cI == 0 || cI == cols
                    let jx = edge ? 0 : rng.range(-0.3, 0.3) * cw, jy = edge ? 0 : rng.range(-0.3, 0.3) * cw
                    row.append(CGPoint(x: CGFloat(cI) * cw + jx, y: CGFloat(r) * cw + jy))
                }
                pts.append(row)
            }
            func tint(_ p: CGPoint, _ j: CGFloat) -> UIColor {
                let t = min(1, max(0, (p.y / h) * 0.7 + (p.x / w) * 0.3 + j))
                let stops = max(2, spec.colors.count)
                let f = t * CGFloat(stops - 1)
                let i = min(stops - 2, Int(f))
                return c(i).mixed(with: c(i + 1), f - CGFloat(i))
            }
            for r in 0..<rows { for cI in 0..<cols {
                let a = pts[r][cI], b = pts[r][cI + 1], d = pts[r + 1][cI], e = pts[r + 1][cI + 1]
                for tri in [[a, b, d], [b, e, d]] {
                    let mid = CGPoint(x: (tri[0].x + tri[1].x + tri[2].x) / 3, y: (tri[0].y + tri[1].y + tri[2].y) / 3)
                    ctx.setFillColor(tint(mid, rng.range(-0.08, 0.08)).cgColor)
                    ctx.move(to: tri[0]); ctx.addLine(to: tri[1]); ctx.addLine(to: tri[2]); ctx.closePath(); ctx.fillPath()
                }
            } }
        }

        func circles(_ rng: inout SeededRNG) {
            fillAll(c(0))
            let n = 6 + Int(cx * 10)
            for i in 0..<n {
                let r = rng.range(0.1, 0.42) * w
                let p = CGPoint(x: rng.unit() * w, y: rng.unit() * h)
                let col = c(i + 1, rng.range(0.55, 0.95))
                if rng.unit() > 0.65 {
                    ctx.setStrokeColor(col.cgColor); ctx.setLineWidth(w * 0.012)
                    ctx.strokeEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
                } else {
                    ctx.setFillColor(col.cgColor)
                    ctx.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
                }
            }
        }

        func waves(_ rng: inout SeededRNG) {
            angled([c(0), c(1)], angle: 180)
            let layers = 3 + Int(cx * 5)
            for l in 0..<layers {
                let t = CGFloat(l) / CGFloat(max(1, layers - 1))
                let base = h * (0.35 + 0.6 * t)
                let amp = h * rng.range(0.015, 0.06)
                let f = rng.range(0.8, 2.4), ph = rng.range(0, .pi * 2)
                let path = CGMutablePath()
                path.move(to: CGPoint(x: 0, y: h))
                var x: CGFloat = 0
                while x <= w + 4 { path.addLine(to: CGPoint(x: x, y: base + sin(x / w * f * .pi * 2 + ph) * amp)); x += max(2, w / 160) }
                path.addLine(to: CGPoint(x: w, y: h)); path.closeSubpath()
                ctx.addPath(path); ctx.setFillColor(c(l + 2, 0.85).cgColor); ctx.fillPath()
            }
        }

        func rings(_ rng: inout SeededRNG) {
            angled([c(0), c(1)], angle: spec.angle)
            let center = CGPoint(x: w * rng.range(0.3, 0.7), y: h * rng.range(0.35, 0.6))
            blob(at: center, radius: h * 0.5, color: c(2), alpha: 0.5)
            let n = 8 + Int(cx * 14)
            for i in 1...n {
                let r = CGFloat(i) * w * 0.07
                ctx.setStrokeColor(c(2 + i % max(1, spec.colors.count - 2), max(0.06, 0.7 - CGFloat(i) * 0.04)).cgColor)
                ctx.setLineWidth(max(1, w * 0.004))
                ctx.strokeEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            }
        }

        func glass(_ rng: inout SeededRNG) {
            angled([c(0), c(1)], angle: spec.angle)
            for i in 0..<4 { blob(at: CGPoint(x: rng.unit() * w, y: rng.unit() * h), radius: h * 0.35, color: c(i + 2), alpha: 0.9) }
            let n = 3 + Int(cx * 3)
            for _ in 0..<n {
                let rw = rng.range(0.35, 0.8) * w, rh = rng.range(0.14, 0.34) * h
                let rect = CGRect(x: rng.range(-0.1, 0.6) * w, y: rng.range(0.05, 0.85) * h, width: rw, height: rh)
                let path = UIBezierPath(roundedRect: rect, cornerRadius: min(rw, rh) * 0.28)
                ctx.saveGState()
                ctx.setShadow(offset: CGSize(width: 0, height: w * 0.02), blur: w * 0.05, color: UIColor.black.withAlphaComponent(0.25).cgColor)
                ctx.setFillColor(UIColor.white.withAlphaComponent(0.14).cgColor)
                ctx.addPath(path.cgPath); ctx.fillPath()
                ctx.restoreGState()
                ctx.saveGState(); ctx.addPath(path.cgPath); ctx.clip()
                linearGradient([UIColor.white.withAlphaComponent(0.22), UIColor.white.withAlphaComponent(0.02)], from: CGPoint(x: rect.minX, y: rect.minY), to: CGPoint(x: rect.maxX, y: rect.maxY))
                ctx.restoreGState()
                ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.45).cgColor); ctx.setLineWidth(max(1, w * 0.003))
                ctx.addPath(path.cgPath); ctx.strokePath()
            }
        }

        func minimal(_ rng: inout SeededRNG) {
            fillAll(c(0))
            let shape = Int(rng.unit() * 3)
            let col = c(1)
            ctx.setFillColor(col.cgColor); ctx.setStrokeColor(col.cgColor)
            switch shape {
            case 0:
                let r = w * 0.55
                ctx.fillEllipse(in: CGRect(x: w * 0.5 - r, y: h * 0.78 - r, width: r * 2, height: r * 2))
            case 1:
                let r = w * 0.34, rect = CGRect(x: w / 2 - r, y: h * 0.4 - r, width: r * 2, height: r * 2)
                ctx.setLineWidth(w * 0.012); ctx.strokeEllipse(in: rect)
                ctx.fillEllipse(in: rect.insetBy(dx: r * 0.7, dy: r * 0.7))
            default:
                let rect = CGRect(x: w * 0.18, y: h * 0.52, width: w * 0.64, height: h * 0.5)
                ctx.addPath(UIBezierPath(roundedRect: rect, byRoundingCorners: [.topLeft, .topRight], cornerRadii: CGSize(width: w * 0.32, height: w * 0.32)).cgPath); ctx.fillPath()
            }
            if spec.colors.count > 2 { blob(at: CGPoint(x: w * 0.5, y: h * 0.1), radius: h * 0.45, color: c(2), alpha: 0.25) }
        }

        func glow() {
            fillAll(c(0))
            blob(at: CGPoint(x: w / 2, y: h * 1.02), radius: h * (0.35 + cx * 0.3), color: c(1), alpha: 0.9)
            if spec.colors.count > 2 { blob(at: CGPoint(x: w / 2, y: -h * 0.02), radius: h * 0.28, color: c(2), alpha: 0.35) }
        }

        func mountains(_ rng: inout SeededRNG) {
            linearGradient([c(0), c(1), c(2)], from: .zero, to: CGPoint(x: 0, y: h * 0.7), locations: [0, 0.6, 1])
            let sunC = CGPoint(x: w * rng.range(0.3, 0.7), y: h * rng.range(0.28, 0.42))
            blob(at: sunC, radius: w * 0.9, color: c(3), alpha: 0.35)
            ctx.setFillColor(c(3).mixed(with: .white, 0.5).cgColor)
            ctx.fillEllipse(in: CGRect(x: sunC.x - w * 0.09, y: sunC.y - w * 0.09, width: w * 0.18, height: w * 0.18))
            let layers = 3 + Int(cx * 3)
            for l in 0..<layers {
                let t = CGFloat(l) / CGFloat(layers)
                let base = h * (0.52 + 0.4 * t)
                let amp = h * (0.16 - 0.08 * t)
                let r1 = rng.range(0, 100), r2 = rng.range(0, 100)
                let path = CGMutablePath(); path.move(to: CGPoint(x: 0, y: h))
                var x: CGFloat = 0
                while x <= w + 4 {
                    let u = x / w
                    let y = base - amp * (0.55 * abs(sin(u * 3.1 + r1)) + 0.3 * abs(sin(u * 7.3 + r2)) + 0.15 * sin(u * 17 + r1))
                    path.addLine(to: CGPoint(x: x, y: y)); x += max(2, w / 200)
                }
                path.addLine(to: CGPoint(x: w, y: h)); path.closeSubpath()
                let shade = c(4).mixed(with: c(0), 1 - t)
                ctx.addPath(path); ctx.setFillColor(shade.mixed(with: .black, t * 0.45).cgColor); ctx.fillPath()
                // haze
                linearGradient([c(2, 0.0), c(2, 0.25 * (1 - t))], from: CGPoint(x: 0, y: base - amp), to: CGPoint(x: 0, y: base + amp * 0.5), in: CGRect(x: 0, y: base - amp, width: w, height: amp * 1.5))
            }
        }

        func skyline(_ rng: inout SeededRNG) {
            linearGradient([c(0), c(1), c(2)], from: .zero, to: CGPoint(x: 0, y: h * 0.75), locations: [0, 0.55, 1])
            stars(&rng, count: 90, tint: c(3))
            let moon = CGPoint(x: w * rng.range(0.55, 0.78), y: h * rng.range(0.2, 0.3))
            blob(at: moon, radius: w * 0.7, color: c(3), alpha: 0.4)
            ctx.setFillColor(UIColor.white.mixed(with: c(3), 0.15).cgColor)
            ctx.fillEllipse(in: CGRect(x: moon.x - w * 0.14, y: moon.y - w * 0.14, width: w * 0.28, height: w * 0.28))
            let layers = 3
            for l in 0..<layers {
                let t = CGFloat(l) / CGFloat(layers - 1)
                let baseY = h * (0.66 + 0.1 * t)
                var x: CGFloat = -w * 0.05
                let tone = c(0).mixed(with: .black, 0.35 + 0.3 * t)
                while x < w {
                    let bw = rng.range(0.05, 0.14) * w * (1 + (1 - t) * 0.3)
                    let bh = rng.range(0.06, 0.26) * h * (1 - t * 0.4)
                    let rect = CGRect(x: x, y: baseY - bh, width: bw, height: h - baseY + bh)
                    ctx.setFillColor(tone.cgColor); ctx.fill(rect)
                    if l > 0 || cx > 0.3 {
                        let wc = c(4 + Int(rng.unit() * 2))
                        let ws = bw / 6
                        var yy = rect.minY + ws
                        while yy < rect.minY + bh {
                            var xx = rect.minX + ws
                            while xx < rect.maxX - ws * 1.5 {
                                if rng.unit() > 0.62 { ctx.setFillColor(wc.withAlphaComponent(rng.range(0.4, 0.95)).cgColor); ctx.fill(CGRect(x: xx, y: yy, width: ws * 0.8, height: ws * 1.1)) }
                                xx += ws * 2
                            }
                            yy += ws * 2.2
                        }
                    }
                    x += bw + rng.range(0, 0.02) * w
                }
            }
            linearGradient([c(2, 0), c(2, 0.35)], from: CGPoint(x: 0, y: h * 0.55), to: CGPoint(x: 0, y: h * 0.78))
        }

        func hexGrid(_ rng: inout SeededRNG) {
            angled([c(0), c(1)], angle: 180)
            let r = w / (5 + cx * 4)
            let hw = r * sqrt(3)
            ctx.setLineWidth(max(1, w * 0.003))
            var row = 0
            var y: CGFloat = -r
            while y < h + r {
                var x: CGFloat = row % 2 == 0 ? 0 : -hw / 2
                while x < w + hw {
                    let path = CGMutablePath()
                    for k in 0..<6 {
                        let a = CGFloat(k) * .pi / 3 + .pi / 6
                        let pt = CGPoint(x: x + cos(a) * r * 0.94, y: y + sin(a) * r * 0.94)
                        k == 0 ? path.move(to: pt) : path.addLine(to: pt)
                    }
                    path.closeSubpath()
                    let roll = rng.unit()
                    if roll > 0.88 { ctx.addPath(path); ctx.setFillColor(c(2 + Int(rng.unit() * 2), 0.28).cgColor); ctx.fillPath() }
                    let lineAlpha = 0.10 + 0.35 * max(0, 1 - abs(y - h * 0.5) / (h * 0.6))
                    ctx.addPath(path); ctx.setStrokeColor(c(2, roll > 0.93 ? 1 : lineAlpha).cgColor); ctx.strokePath()
                    x += hw
                }
                y += r * 1.5; row += 1
            }
            blob(at: CGPoint(x: w * 0.5, y: h * 0.5), radius: h * 0.4, color: c(2), alpha: 0.18)
        }

        func retroArcs(_ rng: inout SeededRNG) {
            fillAll(c(0))
            let center = CGPoint(x: w * rng.range(0.25, 0.75), y: h * 0.72)
            let bands = max(3, min(7, spec.colors.count + 2))
            for i in (0..<bands).reversed() {
                let r = w * (0.2 + 0.16 * CGFloat(i + 1))
                ctx.setFillColor(c(i + 1).cgColor)
                ctx.fillEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            }
            ctx.setFillColor(c(0).cgColor)
            ctx.fill(CGRect(x: 0, y: center.y, width: w, height: h - center.y))
            // ground stripes
            var y = center.y, th = h * 0.006
            while y < h { ctx.setFillColor(c(1 + Int(y) % bands).cgColor); ctx.fill(CGRect(x: 0, y: y, width: w, height: th)); y += th * 2.6; th *= 1.28 }
        }

        func photo() {
            fillAll(c(0))
            guard let file = spec.photoFile, let img = WallpaperRenderer.photoLoader(file) else {
                angled([c(0), c(1)], angle: spec.angle); return
            }
            let fit = max(w / img.size.width, h / img.size.height) * CGFloat(max(1, spec.zoom))
            let dw = img.size.width * fit, dh = img.size.height * fit
            let maxX = (dw - w) / 2, maxY = (dh - h) / 2
            let ox = -CGFloat(spec.offsetX) * maxX, oy = -CGFloat(spec.offsetY) * maxY
            img.draw(in: CGRect(x: (w - dw) / 2 + ox, y: (h - dh) / 2 + oy, width: dw, height: dh))
        }
    }
}
