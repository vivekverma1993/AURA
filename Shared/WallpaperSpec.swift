import Foundation
import CoreGraphics

enum WallpaperCategory: String, Codable, CaseIterable, Identifiable, Hashable {
    case minimalist, amoled, abstract, nature, space, neon, cyberpunk, luxury, anime, gradient, glass, geometric, retro, gaming
    var id: String { rawValue }
    var title: String {
        switch self {
        case .minimalist: "Minimalist"
        case .amoled: "AMOLED Black"
        case .abstract: "Abstract"
        case .nature: "Nature"
        case .space: "Space"
        case .neon: "Neon"
        case .cyberpunk: "Cyberpunk"
        case .luxury: "Luxury"
        case .anime: "Anime-inspired"
        case .gradient: "Gradient"
        case .glass: "Glassmorphism"
        case .geometric: "Geometric"
        case .retro: "Retro"
        case .gaming: "Gaming"
        }
    }
    var symbol: String {
        switch self {
        case .minimalist: "circle"
        case .amoled: "moon.fill"
        case .abstract: "scribble.variable"
        case .nature: "leaf.fill"
        case .space: "sparkles"
        case .neon: "bolt.fill"
        case .cyberpunk: "building.2.fill"
        case .luxury: "crown.fill"
        case .anime: "moon.stars.fill"
        case .gradient: "square.fill.on.circle.fill"
        case .glass: "square.on.square"
        case .geometric: "triangle.fill"
        case .retro: "sun.horizon.fill"
        case .gaming: "gamecontroller.fill"
        }
    }
}

enum WallpaperStyle: String, Codable, CaseIterable, Identifiable, Hashable {
    case linear, mesh, aurora, space, synthwave, triangles, circles, waves, rings, glass
    case minimal, glow, mountains, skyline, hexGrid, retroArcs, photo
    var id: String { rawValue }
    var title: String {
        switch self {
        case .linear: "Linear"
        case .mesh: "Mesh"
        case .aurora: "Aurora"
        case .space: "Cosmos"
        case .synthwave: "Synthwave"
        case .triangles: "Low-poly"
        case .circles: "Bauhaus"
        case .waves: "Waves"
        case .rings: "Rings"
        case .glass: "Glass"
        case .minimal: "Minimal"
        case .glow: "Glow"
        case .mountains: "Mountains"
        case .skyline: "Skyline"
        case .hexGrid: "Hex grid"
        case .retroArcs: "Retro arcs"
        case .photo: "Photo"
        }
    }
}

struct OverlaySpec: Codable, Hashable {
    enum Direction: String, Codable, CaseIterable, Hashable { case bottom, top, radial
        var title: String { rawValue.capitalized }
    }
    var enabled = false
    var colorHex = "#000000"
    var opacity = 0.5
    var direction: Direction = .bottom
}

/// A fully reproducible recipe for a wallpaper. All rendering is deterministic for a given spec.
struct WallpaperSpec: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var name: String = "Untitled"
    var category: WallpaperCategory = .gradient
    var style: WallpaperStyle = .linear
    var colors: [String] = ["#0F2027", "#2C5364"]
    var angle: Double = 160
    var seed: Int = 1
    var complexity: Double = 0.5
    var noise: Double = 0
    var blur: Double = 0
    var brightness: Double = 0
    var contrast: Double = 1
    var saturation: Double = 1
    var overlay = OverlaySpec()
    var photoFile: String?
    var zoom: Double = 1
    var offsetX: Double = 0
    var offsetY: Double = 0
    var isBuiltIn = false
    var createdAt = Date()

    func color(_ i: Int) -> String { colors.isEmpty ? "#000000" : colors[i % colors.count] }
}

enum DeviceResolution: String, CaseIterable, Identifiable {
    case iPhone17ProMax, iPhone17Pro, iPhone16Plus, iPhone15Pro, iPhoneAir, iPhoneSE
    var id: String { rawValue }
    var title: String {
        switch self {
        case .iPhone17ProMax: "iPhone 17 Pro Max · 1320×2868"
        case .iPhone17Pro: "iPhone 17 Pro · 1206×2622"
        case .iPhoneAir: "iPhone Air · 1260×2736"
        case .iPhone16Plus: "iPhone Plus / Pro Max (15–16) · 1290×2796"
        case .iPhone15Pro: "iPhone 15 / 16 · 1179×2556"
        case .iPhoneSE: "iPhone SE · 750×1334"
        }
    }
    var pixels: CGSize {
        switch self {
        case .iPhone17ProMax: CGSize(width: 1320, height: 2868)
        case .iPhone17Pro: CGSize(width: 1206, height: 2622)
        case .iPhoneAir: CGSize(width: 1260, height: 2736)
        case .iPhone16Plus: CGSize(width: 1290, height: 2796)
        case .iPhone15Pro: CGSize(width: 1179, height: 2556)
        case .iPhoneSE: CGSize(width: 750, height: 1334)
        }
    }
}
