import Foundation

enum IconShape: String, Codable, CaseIterable, Identifiable, Hashable {
    case squircle, roundedSquare, circle, square, hexagon
    var id: String { rawValue }
    var title: String { switch self { case .squircle: "Squircle"; case .roundedSquare: "Rounded"; case .circle: "Circle"; case .square: "Square"; case .hexagon: "Hexagon" } }
}

enum IconFill: String, Codable, CaseIterable, Identifiable, Hashable {
    case solid, gradient, glass, mono
    var id: String { rawValue }
    var title: String { switch self { case .solid: "Solid"; case .gradient: "Gradient"; case .glass: "Glass"; case .mono: "Monochrome" } }
}

struct IconStyle: Codable, Hashable {
    var shape: IconShape = .squircle
    var fill: IconFill = .gradient
    var colors: [String] = ["#5B6CFF", "#9B5DE5"]
    var foreground = "#FFFFFF"
    var symbolScale = 0.5
    var symbolWeight: FontWeightChoice = .semibold
    var borderWidth = 0.0
    var borderColor = "#FFFFFF"
    var shadow = 0.3
    var minimal = false
    var useBrandTints = false
}

struct IconOverride: Codable, Hashable {
    var symbol: String?
    var backgroundHex: String?
    var foregroundHex: String?
    var imageFile: String?
}

struct IconPackSpec: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var name: String = "My Icon Pack"
    var style = IconStyle()
    var overrides: [String: IconOverride] = [:]
    var isBuiltIn = false
}

struct AppIconInfo: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let brand: String
}

enum AppCatalog {
    static let apps: [AppIconInfo] = [
        .init(id: "phone", name: "Phone", symbol: "phone.fill", brand: "#34C759"),
        .init(id: "messages", name: "Messages", symbol: "message.fill", brand: "#30D158"),
        .init(id: "safari", name: "Safari", symbol: "safari.fill", brand: "#0A84FF"),
        .init(id: "camera", name: "Camera", symbol: "camera.fill", brand: "#8E8E93"),
        .init(id: "photos", name: "Photos", symbol: "photo.fill", brand: "#FF9F0A"),
        .init(id: "settings", name: "Settings", symbol: "gearshape.fill", brand: "#8E8E93"),
        .init(id: "whatsapp", name: "WhatsApp", symbol: "bubble.left.and.text.bubble.right.fill", brand: "#25D366"),
        .init(id: "instagram", name: "Instagram", symbol: "camera.viewfinder", brand: "#E1306C"),
        .init(id: "youtube", name: "YouTube", symbol: "play.rectangle.fill", brand: "#FF3B30"),
        .init(id: "gmail", name: "Gmail", symbol: "envelope.fill", brand: "#EA4335"),
        .init(id: "maps", name: "Maps", symbol: "map.fill", brand: "#32ADE6"),
        .init(id: "calendar", name: "Calendar", symbol: "calendar", brand: "#FF453A"),
        .init(id: "notes", name: "Notes", symbol: "note.text", brand: "#FFD60A"),
        .init(id: "music", name: "Music", symbol: "music.note", brand: "#FF2D55"),
        .init(id: "calculator", name: "Calculator", symbol: "plus.forwardslash.minus", brand: "#FF9500"),
        .init(id: "clock", name: "Clock", symbol: "clock.fill", brand: "#636366"),
        .init(id: "fitness", name: "Fitness", symbol: "figure.run", brand: "#A4FF3C"),
        .init(id: "appstore", name: "App Store", symbol: "bag.fill", brand: "#0A84FF"),
    ]
    static func app(_ id: String) -> AppIconInfo? { apps.first { $0.id == id } }
}

enum ThemeTag: String, Codable, CaseIterable, Hashable {
    case featured, seasonal, minimal, amoled, popular, new
    var title: String {
        switch self {
        case .featured: "Featured"
        case .seasonal: "Seasonal"
        case .minimal: "Minimal"
        case .amoled: "AMOLED"
        case .popular: "Popular"
        case .new: "New"
        }
    }
}

struct ThemeDefinition: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var name: String = "Untitled Theme"
    var tagline: String = ""
    /// [background, surface, primary, accent, text]
    var palette: [String] = ["#0B0B12", "#1B1B2F", "#7C83FF", "#FF7AC6", "#F2F2F7"]
    var homeWallpaper = WallpaperSpec()
    var lockWallpaper = WallpaperSpec()
    var iconPack = IconPackSpec()
    var widgets: [WidgetDesign] = []
    var fontDesign: FontDesignChoice = .rounded
    var fontWeight: FontWeightChoice = .semibold
    var tags: [ThemeTag] = []
    var isBuiltIn = false
    var createdAt = Date()
    var modifiedAt = Date()

    private static let defaultPalette = ["#0B0B12", "#1B1B2F", "#7C83FF", "#FF7AC6", "#F2F2F7"]

    var isLight: Bool { contrastRatio(swatch(0), "#FFFFFF") < 3 }

    /// Safe palette access — never crashes on short/imported palettes.
    func swatch(_ index: Int) -> String {
        let p = palette.isEmpty ? Self.defaultPalette : palette
        return p[min(max(0, index), p.count - 1)]
    }

    /// Ensures palette always has 5 entries for UI that indexes 0…4.
    func normalized() -> ThemeDefinition {
        var t = self
        var p = t.palette.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        if p.isEmpty { p = Self.defaultPalette }
        while p.count < 5 { p.append(p[p.count % max(p.count, 1)]) }
        t.palette = Array(p.prefix(5))
        return t
    }

    func duplicated() -> ThemeDefinition {
        var t = self.normalized()
        t.id = UUID().uuidString
        t.name = name + " Copy"
        t.isBuiltIn = false
        t.tags = []
        t.createdAt = Date(); t.modifiedAt = Date()
        t.homeWallpaper.id = UUID().uuidString; t.homeWallpaper.isBuiltIn = false
        t.lockWallpaper.id = UUID().uuidString; t.lockWallpaper.isBuiltIn = false
        t.iconPack.id = UUID().uuidString; t.iconPack.isBuiltIn = false
        t.widgets = t.widgets.map { var w = $0; w.id = UUID().uuidString; w.isBuiltIn = false; return w }
        return t
    }
}

enum AppearancePreference: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

struct Preferences: Codable, Hashable {
    var appearance: AppearancePreference = .system
    var hapticsEnabled = true
    var exportDevice: String = DeviceResolution.iPhone17Pro.rawValue
    var showOnboardingTips = true
}

struct RecentItem: Codable, Hashable, Identifiable {
    enum Kind: String, Codable { case theme, wallpaper, widget, iconPack }
    var kind: Kind
    var itemID: String
    var date: Date
    var id: String { "\(kind.rawValue)-\(itemID)" }
}
