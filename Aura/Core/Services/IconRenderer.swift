import UIKit

enum IconRenderer {
    private static let cache: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.countLimit = 400; return c }()

    /// - Parameter bleed: export mode. Rounded shapes fill the whole square so iOS can apply its own mask
    ///   (Shortcuts home-screen icons are masked by the system).
    static func render(app: AppIconInfo, pack: IconPackSpec, size: CGFloat = 1024, bleed: Bool = false) -> UIImage {
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1; fmt.opaque = bleed
        let rect = CGRect(x: 0, y: 0, width: size, height: size)
        return UIGraphicsImageRenderer(size: rect.size, format: fmt).image { rc in
            let ctx = rc.cgContext
            let style = pack.style
            let ov = pack.overrides[app.id]
            let fullBleed = bleed && (style.shape == .squircle || style.shape == .roundedSquare || style.shape == .square)
            let shapePath = path(for: fullBleed ? .square : style.shape, in: rect)

            // Colors
            var c0 = UIColor(hex: style.colors.first ?? "#444444"), c1 = UIColor(hex: style.colors.count > 1 ? style.colors[1] : (style.colors.first ?? "#222222"))
            var fg = UIColor(hex: style.foreground)
            if style.useBrandTints {
                let b = UIColor(hex: app.brand)
                c0 = b.mixed(with: .white, 0.18); c1 = b.mixed(with: .black, 0.28)
            }
            if let h = ov?.backgroundHex { c0 = UIColor(hex: h); c1 = c0.mixed(with: .black, 0.25) }
            if let h = ov?.foregroundHex { fg = UIColor(hex: h) }

            if bleed { UIColor.black.setFill(); ctx.fill(rect) }
            ctx.saveGState()
            ctx.addPath(shapePath.cgPath); ctx.clip()
            let space = CGColorSpaceCreateDeviceRGB()

            if let file = ov?.imageFile, let img = SharedStore.loadImage(named: file) {
                let k = max(size / img.size.width, size / img.size.height)
                img.draw(in: CGRect(x: (size - img.size.width * k) / 2, y: (size - img.size.height * k) / 2, width: img.size.width * k, height: img.size.height * k))
            } else {
                switch style.fill {
                case .solid, .mono:
                    ctx.setFillColor(c0.cgColor); ctx.fill(rect)
                case .gradient:
                    let g = CGGradient(colorsSpace: space, colors: [c0.cgColor, c1.cgColor] as CFArray, locations: [0, 1])!
                    ctx.drawLinearGradient(g, start: .zero, end: CGPoint(x: size, y: size), options: [])
                case .glass:
                    let back = CGGradient(colorsSpace: space, colors: [c0.mixed(with: .black, 0.2).cgColor, c1.mixed(with: .black, 0.55).cgColor] as CFArray, locations: [0, 1])!
                    ctx.drawLinearGradient(back, start: .zero, end: CGPoint(x: size, y: size), options: [])
                    let orb = CGGradient(colorsSpace: space, colors: [c0.withAlphaComponent(0.9).cgColor, c0.withAlphaComponent(0).cgColor] as CFArray, locations: [0, 1])!
                    ctx.drawRadialGradient(orb, startCenter: CGPoint(x: size * 0.25, y: size * 0.2), startRadius: 0, endCenter: CGPoint(x: size * 0.25, y: size * 0.2), endRadius: size * 0.75, options: [])
                    let sheen = CGGradient(colorsSpace: space, colors: [UIColor.white.withAlphaComponent(0.34).cgColor, UIColor.white.withAlphaComponent(0.04).cgColor] as CFArray, locations: [0, 1])!
                    ctx.drawLinearGradient(sheen, start: .zero, end: CGPoint(x: 0, y: size * 0.55), options: [])
                }
            }
            ctx.restoreGState()

            // Symbol
            if ov?.imageFile == nil {
                let symbol = ov?.symbol ?? app.symbol
                let scale = style.minimal ? min(style.symbolScale, 0.46) : style.symbolScale
                let weight: UIImage.SymbolWeight = style.minimal ? .light : uiWeight(style.symbolWeight)
                let cfg = UIImage.SymbolConfiguration(pointSize: size * scale, weight: weight)
                if let sym = UIImage(systemName: symbol, withConfiguration: cfg) ?? UIImage(systemName: "app.fill", withConfiguration: cfg) {
                    let tint = style.fill == .mono ? fg : (style.fill == .glass ? UIColor.white : fg)
                    let tinted = sym.withTintColor(tint, renderingMode: .alwaysOriginal)
                    let fit = min(size * scale / tinted.size.width, size * scale / tinted.size.height, 1.6)
                    let sw = tinted.size.width * max(fit, 0.01), sh = tinted.size.height * max(fit, 0.01)
                    ctx.saveGState()
                    if style.shadow > 0 && !style.minimal {
                        ctx.setShadow(offset: CGSize(width: 0, height: size * 0.012), blur: size * 0.035, color: UIColor.black.withAlphaComponent(0.35 * style.shadow).cgColor)
                    }
                    tinted.draw(in: CGRect(x: (size - sw) / 2, y: (size - sh) / 2, width: sw, height: sh))
                    ctx.restoreGState()
                }
            }

            // Border / glass rim
            var bw = style.borderWidth * Double(size) / 512
            var bc = UIColor(hex: style.borderColor)
            if style.minimal && bw == 0 { bw = Double(size) / 170; bc = fg.withAlphaComponent(0.6) }
            if style.fill == .glass && bw == 0 { bw = Double(size) / 200; bc = UIColor.white.withAlphaComponent(0.55) }
            if bw > 0 && !fullBleed {
                ctx.setStrokeColor(bc.cgColor); ctx.setLineWidth(bw)
                ctx.addPath(path(for: style.shape, in: rect.insetBy(dx: bw / 2, dy: bw / 2)).cgPath); ctx.strokePath()
            } else if bw > 0 {
                ctx.setStrokeColor(bc.cgColor); ctx.setLineWidth(bw * 1.4)
                ctx.addPath(path(for: .roundedSquare, in: rect.insetBy(dx: size * 0.06, dy: size * 0.06)).cgPath); ctx.strokePath()
            }
        }
    }

    static func cached(app: AppIconInfo, pack: IconPackSpec, size: CGFloat = 256) -> UIImage {
        let key = "\(app.id)-\(pack.hashValue)-\(Int(size))" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let img = render(app: app, pack: pack, size: size)
        cache.setObject(img, forKey: key); return img
    }

    static func path(for shape: IconShape, in r: CGRect) -> UIBezierPath {
        switch shape {
        case .squircle: return UIBezierPath(roundedRect: r, cornerRadius: r.width * 0.2237)       // continuous-corner approximation
        case .roundedSquare: return UIBezierPath(roundedRect: r, cornerRadius: r.width * 0.16)
        case .square: return UIBezierPath(rect: r)
        case .circle: return UIBezierPath(ovalIn: r)
        case .hexagon:
            let p = UIBezierPath(); let c = CGPoint(x: r.midX, y: r.midY); let rad = r.width / 2
            for i in 0..<6 { let a = CGFloat(i) * .pi / 3 - .pi / 2; let pt = CGPoint(x: c.x + cos(a) * rad, y: c.y + sin(a) * rad); i == 0 ? p.move(to: pt) : p.addLine(to: pt) }
            p.close(); return p
        }
    }

    private static func uiWeight(_ w: FontWeightChoice) -> UIImage.SymbolWeight {
        switch w { case .light: .light; case .regular: .regular; case .medium: .medium; case .semibold: .semibold; case .bold: .bold; case .heavy: .heavy }
    }
}
