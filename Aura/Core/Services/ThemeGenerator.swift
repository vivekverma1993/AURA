import UIKit

/// Builds fully coordinated (and fully editable) themes from a color palette, and random palettes.
enum ThemeGenerator {
    enum Harmony: CaseIterable { case analogous, complementary, triadic, splitComplementary, monochrome }

    // MARK: Palettes
    static func randomPalette(seed: Int) -> [String] {
        var rng = SeededRNG(seed: seed)
        let h0 = rng.unit()
        let harmony = Harmony.allCases[Int(rng.unit() * CGFloat(Harmony.allCases.count)) % Harmony.allCases.count]
        func wrap(_ h: CGFloat) -> CGFloat { h - floor(h) }
        let offsets: [CGFloat]
        switch harmony {
        case .analogous: offsets = [0, 0.06, -0.06]
        case .complementary: offsets = [0, 0.5, 0.5]
        case .triadic: offsets = [0, 1.0 / 3, 2.0 / 3]
        case .splitComplementary: offsets = [0, 0.42, 0.58]
        case .monochrome: offsets = [0, 0, 0.02]
        }
        let dark = UIColor(hue: wrap(h0 + offsets[0]), saturation: rng.range(0.45, 0.8), brightness: rng.range(0.07, 0.16), alpha: 1)
        let mid = UIColor(hue: wrap(h0 + offsets[1] * 0.5), saturation: rng.range(0.55, 0.85), brightness: rng.range(0.32, 0.55), alpha: 1)
        let accent = UIColor(hue: wrap(h0 + offsets[1]), saturation: harmony == .monochrome ? 0.5 : rng.range(0.6, 0.9), brightness: rng.range(0.85, 1), alpha: 1)
        let accent2 = UIColor(hue: wrap(h0 + offsets[2]), saturation: rng.range(0.45, 0.8), brightness: rng.range(0.8, 1), alpha: 1)
        let light = UIColor(hue: wrap(h0), saturation: rng.range(0.03, 0.12), brightness: 0.97, alpha: 1)
        return [dark, mid, accent, accent2, light].map(\.hexString)
    }

    static func randomTheme(seed: Int = Int.random(in: 1...1_000_000)) -> ThemeDefinition {
        var t = make(fromPalette: randomPalette(seed: seed), name: randomName(seed: seed), seed: seed)
        t.tagline = "Randomized · seed \(seed)"
        return t
    }

    static func randomName(seed: Int) -> String {
        var rng = SeededRNG(seed: seed &+ 99)
        let a = ["Velvet", "Quiet", "Electric", "Lunar", "Amber", "Cobalt", "Hush", "Solar", "Mirage", "Indigo", "Coral", "Frosted", "Neon", "Drift", "Opal"]
        let b = ["Hour", "Tide", "Bloom", "Static", "Garden", "Signal", "Dusk", "Echo", "Horizon", "Glow", "Orbit", "Harbor", "Canvas", "Pulse", "Mist"]
        return "\(a[Int(rng.unit() * CGFloat(a.count)) % a.count]) \(b[Int(rng.unit() * CGFloat(b.count)) % b.count])"
    }

    // MARK: Theme
    /// `colors` may be any size ≥ 1 (e.g. from `PaletteExtractor`). Output is deterministic per (colors, seed).
    static func make(fromPalette colors: [String], name: String, seed: Int) -> ThemeDefinition {
        let ui = (colors.isEmpty ? ["#3A3A5C"] : colors).map { UIColor(hex: $0) }
        let byLum = ui.sorted { $0.luminance < $1.luminance }
        let bySat = ui.sorted { $0.hsb.s * (0.4 + $0.hsb.b) > $1.hsb.s * (0.4 + $1.hsb.b) }
        let base = byLum.first ?? UIColor(hex: "#101018")
        let bg1 = base.hsb.b > 0.3 ? base.mixed(with: .black, 0.72) : base.mixed(with: .black, 0.35)
        let accent = brighten(bySat.first ?? base)
        let second = bySat.count > 1 ? brighten(bySat[1]) : accent.mixed(with: .white, 0.35)
        let bg2 = bg1.mixed(with: accent, 0.28)
        let last = byLum.last ?? UIColor.white
        let light = last.hsb.b > 0.85 && last.hsb.s < 0.25 ? last : UIColor.white.mixed(with: accent, 0.06)

        var rng = SeededRNG(seed: seed)
        let styles: [WallpaperStyle] = [.mesh, .aurora, .space, .glass, .waves, .rings, .glow, .triangles, .mountains, .hexGrid, .minimal, .skyline]
        let style = styles[Int(rng.unit() * CGFloat(styles.count)) % styles.count]
        let c3 = byLum.count > 2 ? byLum[byLum.count / 2] : second
        let wpColors: [String]
        switch style {
        case .mountains, .skyline: wpColors = [bg1, bg2, accent.mixed(with: bg2, 0.4), light.mixed(with: accent, 0.3), bg1.mixed(with: .black, 0.3), second].map(\.hexString)
        case .glow, .minimal: wpColors = [bg1, accent, second].map(\.hexString)
        default: wpColors = [bg1, bg2, accent, second, c3, light.mixed(with: accent, 0.5)].map(\.hexString)
        }
        var home = WallpaperSpec(name: "\(name) Home", category: category(for: style), style: style, colors: wpColors, angle: Double(rng.range(120, 210)), seed: Int(rng.unit() * 9999) + 1, complexity: Double(rng.range(0.3, 0.8)))
        home.noise = style == .glass ? 0 : 0.08
        var lock = home
        lock.id = UUID().uuidString
        lock.name = "\(name) Lock"
        lock.seed = home.seed &+ 31
        lock.overlay = OverlaySpec(enabled: true, colorHex: bg1.hexString, opacity: 0.45, direction: .bottom)

        let fills: [IconFill] = [.gradient, .glass, .solid, .gradient]
        var icon = IconStyle()
        icon.fill = fills[Int(rng.unit() * 4) % 4]
        icon.shape = [IconShape.squircle, .squircle, .roundedSquare, .circle][Int(rng.unit() * 4) % 4]
        icon.colors = [accent.hexString, bg2.hexString]
        if icon.fill == .solid { icon.colors = [bg2.mixed(with: .black, 0.2).hexString, bg1.hexString] }
        icon.foreground = icon.fill == .solid ? accent.hexString : textOn(accent, light: "#FFFFFF", dark: "#10101A")
        icon.borderWidth = icon.fill == .solid ? 2 : 0
        icon.borderColor = accent.hexString
        var pack = IconPackSpec(name: "\(name) Icons", style: icon)
        pack.id = UUID().uuidString

        let text = ensureContrast(light.hexString, on: bg1.hexString)
        let fonts: [FontDesignChoice] = [.rounded, .standard, .serif, .monospaced]
        let font = fonts[Int(rng.unit() * 4) % 4]
        func styled(_ kind: WidgetKind) -> WidgetDesign {
            var d = WidgetDesign.make(kind: kind, preset: .midnightBlack, name: "\(name) · \(kind.title)")
            d.bgMode = .gradient; d.bgColors = [bg1.hexString, bg2.hexString]; d.bgAngle = 150
            d.textColor = text; d.accentColor = accent.hexString; d.fontDesign = font
            d.decoration = [DecorationChoice.glow, .ring, .sparkle, .line, .dots][Int(rng.unit() * 5) % 5]
            if kind == .photo || kind == .collage { d.bgMode = .wallpaper; d.bgWallpaper = home }
            return d
        }
        var theme = ThemeDefinition(
            name: name, tagline: "Generated from \(ui.count) colors",
            palette: [bg1, bg2, accent, second, light].map(\.hexString),
            homeWallpaper: home, lockWallpaper: lock, iconPack: pack,
            widgets: [styled(.digitalClock), styled(.calendar), styled(.quote), styled(.habits)],
            fontDesign: font, fontWeight: .semibold)
        theme.createdAt = Date(); theme.modifiedAt = Date()
        return theme
    }

    static func category(for style: WallpaperStyle) -> WallpaperCategory {
        switch style {
        case .mesh, .linear: .gradient
        case .aurora, .waves, .rings, .circles: .abstract
        case .space: .space
        case .glass: .glass
        case .glow: .amoled
        case .triangles, .hexGrid: .geometric
        case .mountains: .nature
        case .minimal: .minimalist
        case .skyline: .cyberpunk
        case .synthwave, .retroArcs: .retro
        case .photo: .abstract
        }
    }

    // MARK: Color helpers
    static func brighten(_ c: UIColor) -> UIColor {
        let h = c.hsb
        return UIColor(hue: h.h, saturation: max(0.35, h.s), brightness: max(0.78, h.b), alpha: 1)
    }

    static func textOn(_ c: UIColor, light: String, dark: String) -> String {
        contrastRatio(c.hexString, light) >= contrastRatio(c.hexString, dark) ? light : dark
    }

    /// Returns `hex` if it has ≥ 4.5:1 contrast on `bg`, otherwise white or near-black, whichever is better.
    static func ensureContrast(_ hex: String, on bg: String) -> String {
        if contrastRatio(hex, bg) >= 4.5 { return hex }
        return contrastRatio("#FFFFFF", bg) >= contrastRatio("#111111", bg) ? "#FFFFFF" : "#111111"
    }
}
