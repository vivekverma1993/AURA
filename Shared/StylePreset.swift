import Foundation
import SwiftUI
import AppIntents

/// Coordinated look shared by themes, widgets and the widget intent picker.
enum PresetChoice: String, Codable, CaseIterable, Identifiable, Hashable, AppEnum {
    case midnightBlack, blackGold, neonCyber, appleMinimal, deepSpace, oceanBlue, japaneseZen, retroSynthwave
    case glassUI, pastelDream, emeraldLuxury, monochrome, autumnEmber, winterFrost, springBloom, summerSunset
    var id: String { rawValue }

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Style")
    static var caseDisplayRepresentations: [PresetChoice: DisplayRepresentation] = [
        .midnightBlack: "Midnight Black",
        .blackGold: "Black & Gold",
        .neonCyber: "Neon Cyberpunk",
        .appleMinimal: "Apple Minimal",
        .deepSpace: "Deep Space",
        .oceanBlue: "Ocean Blue",
        .japaneseZen: "Japanese Zen",
        .retroSynthwave: "Retro Synthwave",
        .glassUI: "Glass UI",
        .pastelDream: "Pastel Dream",
        .emeraldLuxury: "Emerald Luxury",
        .monochrome: "Monochrome",
        .autumnEmber: "Autumn Ember",
        .winterFrost: "Winter Frost",
        .springBloom: "Spring Bloom",
        .summerSunset: "Summer Sunset",
    ]

    var preset: StylePreset { StylePreset.all[self]! }
}

struct StylePreset {
    var name: String
    var bg: [String]
    var angle: Double = 150
    var text: String
    var accent: String
    var font: FontDesignChoice
    var weight: FontWeightChoice = .semibold
    var decoration: DecorationChoice = .none
    var borderWidth: Double = 0
    var borderColor: String = "#FFFFFF"
    var isLight: Bool = false

    func apply(to design: inout WidgetDesign) {
        design.bgMode = .gradient
        design.bgColors = bg
        design.bgAngle = angle
        design.textColor = text
        design.accentColor = accent
        design.fontDesign = font
        design.fontWeight = weight
        design.decoration = decoration
        design.borderWidth = borderWidth
        design.borderColor = borderColor
    }

    static let all: [PresetChoice: StylePreset] = [
        .midnightBlack: .init(name: "Midnight Black", bg: ["#000000", "#0B0B14"], text: "#F2F2F7", accent: "#6E7BFF", font: .rounded, decoration: .glow),
        .blackGold: .init(name: "Black & Gold", bg: ["#0A0A0A", "#1C1608"], text: "#F5E6B8", accent: "#D4AF37", font: .serif, decoration: .line, borderWidth: 1, borderColor: "#D4AF37"),
        .neonCyber: .init(name: "Neon Cyberpunk", bg: ["#0D0221", "#240046"], text: "#E8FBFF", accent: "#FF2A6D", font: .monospaced, decoration: .dots, borderWidth: 1.5, borderColor: "#05D9E8"),
        .appleMinimal: .init(name: "Apple Minimal", bg: ["#F5F5F7", "#FFFFFF"], text: "#1D1D1F", accent: "#0A84FF", font: .standard, weight: .semibold, isLight: true),
        .deepSpace: .init(name: "Deep Space", bg: ["#05060F", "#1A1040"], text: "#E6E8FF", accent: "#8E7CFF", font: .rounded, decoration: .sparkle),
        .oceanBlue: .init(name: "Ocean Blue", bg: ["#0A3D62", "#1E90C8"], text: "#FFFFFF", accent: "#B8F0FF", font: .rounded, decoration: .ring),
        .japaneseZen: .init(name: "Japanese Zen", bg: ["#EFE9DD", "#DCD3C0"], text: "#2B2B2B", accent: "#B5352B", font: .serif, weight: .medium, decoration: .line, isLight: true),
        .retroSynthwave: .init(name: "Retro Synthwave", bg: ["#1A0033", "#5A189A"], text: "#FFF1FA", accent: "#FF6EC7", font: .monospaced, decoration: .glow, borderWidth: 1.5, borderColor: "#FF6EC7"),
        .glassUI: .init(name: "Glass UI", bg: ["#4A6CF7", "#9B5DE5"], text: "#FFFFFF", accent: "#CDE7FF", font: .rounded, decoration: .glow, borderWidth: 1, borderColor: "#FFFFFF"),
        .pastelDream: .init(name: "Pastel Dream", bg: ["#FFD6E8", "#C9E4FF"], text: "#5A4A6A", accent: "#E8508C", font: .rounded, decoration: .sparkle, isLight: true),
        .emeraldLuxury: .init(name: "Emerald Luxury", bg: ["#02140F", "#0B4D3A"], text: "#E6F4EC", accent: "#D4B96A", font: .serif, decoration: .ring, borderWidth: 1, borderColor: "#D4B96A"),
        .monochrome: .init(name: "Monochrome", bg: ["#121212", "#2A2A2A"], text: "#FFFFFF", accent: "#BDBDBD", font: .standard, weight: .bold),
        .autumnEmber: .init(name: "Autumn Ember", bg: ["#2B1306", "#7A2E0B"], text: "#FFEBD6", accent: "#FF9F45", font: .serif, decoration: .glow),
        .winterFrost: .init(name: "Winter Frost", bg: ["#0E2233", "#3B6A8C"], text: "#F0F8FF", accent: "#BFE3FF", font: .rounded, decoration: .sparkle),
        .springBloom: .init(name: "Spring Bloom", bg: ["#E7F6E1", "#FCE4EC"], text: "#2F4A35", accent: "#D6477F", font: .rounded, decoration: .dots, isLight: true),
        .summerSunset: .init(name: "Summer Sunset", bg: ["#FF6B6B", "#FFB86B"], text: "#FFFFFF", accent: "#FFF3B0", font: .rounded, weight: .bold, decoration: .ring),
    ]
}

extension WidgetKind: AppEnum {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Widget Type")
    static var caseDisplayRepresentations: [WidgetKind: DisplayRepresentation] = [
        .digitalClock: "Digital Clock",
        .analogClock: "Analog Clock",
        .date: "Date",
        .calendar: "Calendar",
        .photo: "Photo",
        .collage: "Photo Collage",
        .countdown: "Countdown",
        .quote: "Motivational Quote",
        .habits: "Habit Tracker",
        .progress: "Daily Progress",
        .battery: "Battery",
        .text: "Minimalist Text",
        .emoji: "Custom Emoji",
        .note: "Personal Note",
        .fitness: "Fitness Goal",
    ]
}
extension FontDesignChoice: AppEnum {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Font")
    static var caseDisplayRepresentations: [FontDesignChoice: DisplayRepresentation] = [.standard: "Standard", .rounded: "Rounded", .serif: "Serif", .monospaced: "Monospaced"]
}
extension AlignChoice: AppEnum {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Alignment")
    static var caseDisplayRepresentations: [AlignChoice: DisplayRepresentation] = [.leading: "Leading", .center: "Center", .trailing: "Trailing"]
}
extension DecorationChoice: AppEnum {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Decoration")
    static var caseDisplayRepresentations: [DecorationChoice: DisplayRepresentation] = [.none: "None", .dots: "Dots", .ring: "Ring", .line: "Line", .sparkle: "Sparkles", .glow: "Glow"]
}

extension WidgetDesign {
    /// Starter content for each kind, styled by a preset.
    static func make(kind: WidgetKind, preset: PresetChoice, name: String? = nil) -> WidgetDesign {
        var d = WidgetDesign(name: name ?? kind.title, kind: kind)
        preset.preset.apply(to: &d)
        switch kind {
        case .quote: d.text = "Small steps every day."; d.subtext = "Aura"
        case .countdown: d.text = "Vacation"
        case .text: d.text = "Breathe."; d.subtext = ""; d.alignment = .leading
        case .emoji: d.emoji = "🌙"; d.text = ""
        case .note: d.text = "Call mom\nBuy flowers\nPlan the weekend"; d.subtext = "Reminders"
        case .fitness: d.text = "Move"; d.value = 3; d.goal = 10
        case .photo, .collage:
            d.bgMode = .wallpaper
            d.bgWallpaper = WallpaperSpec(name: "Widget art", category: .abstract, style: .mesh, colors: preset.preset.bg + [preset.preset.accent, preset.preset.text], seed: 7)
            d.text = kind == .photo ? "Golden hour" : ""
            d.padding = 12
        default: break
        }
        return d
    }
}
