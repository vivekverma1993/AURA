import Foundation
import SwiftUI

enum WidgetKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case digitalClock, analogClock, date, calendar, photo, collage, countdown, quote, habits, progress, battery, text, emoji, note, fitness
    var id: String { rawValue }
    var title: String {
        switch self {
        case .digitalClock: "Digital Clock"
        case .analogClock: "Analog Clock"
        case .date: "Date"
        case .calendar: "Calendar"
        case .photo: "Photo"
        case .collage: "Photo Collage"
        case .countdown: "Countdown"
        case .quote: "Motivational Quote"
        case .habits: "Habit Tracker"
        case .progress: "Daily Progress"
        case .battery: "Battery"
        case .text: "Minimalist Text"
        case .emoji: "Custom Emoji"
        case .note: "Personal Note"
        case .fitness: "Fitness Goal"
        }
    }
    var symbol: String {
        switch self {
        case .digitalClock: "clock"
        case .analogClock: "clock.fill"
        case .date: "calendar.day.timeline.left"
        case .calendar: "calendar"
        case .photo: "photo"
        case .collage: "square.grid.2x2"
        case .countdown: "hourglass"
        case .quote: "quote.opening"
        case .habits: "checklist"
        case .progress: "chart.pie"
        case .battery: "battery.75percent"
        case .text: "textformat"
        case .emoji: "face.smiling"
        case .note: "note.text"
        case .fitness: "figure.run"
        }
    }
    var isInteractive: Bool { self == .habits || self == .fitness }
}

enum FontDesignChoice: String, Codable, CaseIterable, Identifiable, Hashable {
    case standard, rounded, serif, monospaced
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var design: Font.Design {
        switch self { case .standard: .default; case .rounded: .rounded; case .serif: .serif; case .monospaced: .monospaced }
    }
}

enum FontWeightChoice: String, Codable, CaseIterable, Identifiable, Hashable {
    case light, regular, medium, semibold, bold, heavy
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var weight: Font.Weight {
        switch self { case .light: .light; case .regular: .regular; case .medium: .medium; case .semibold: .semibold; case .bold: .bold; case .heavy: .heavy }
    }
}

enum AlignChoice: String, Codable, CaseIterable, Identifiable, Hashable {
    case leading, center, trailing
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var horizontal: HorizontalAlignment { switch self { case .leading: .leading; case .center: .center; case .trailing: .trailing } }
    var text: TextAlignment { switch self { case .leading: .leading; case .center: .center; case .trailing: .trailing } }
    var frame: Alignment { switch self { case .leading: .leading; case .center: .center; case .trailing: .trailing } }
}

enum BackgroundMode: String, Codable, CaseIterable, Identifiable, Hashable {
    case solid, gradient, wallpaper, photo
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum DecorationChoice: String, Codable, CaseIterable, Identifiable, Hashable {
    case none, dots, ring, line, sparkle, glow
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

/// Everything needed to render one widget. Used by the in-app live preview *and* the widget extension.
struct WidgetDesign: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var name: String = "My Widget"
    var kind: WidgetKind = .digitalClock

    // Background
    var bgMode: BackgroundMode = .gradient
    var bgColors: [String] = ["#1B1B2F", "#2D2D52"]
    var bgAngle: Double = 150
    var bgWallpaper: WallpaperSpec?
    var bgPhotoFile: String?
    var opacity: Double = 1

    // Typography
    var fontDesign: FontDesignChoice = .rounded
    var fontWeight: FontWeightChoice = .semibold
    var fontScale: Double = 1
    var textColor: String = "#FFFFFF"
    var accentColor: String = "#7C83FF"
    var alignment: AlignChoice = .leading

    // Layout / chrome
    var padding: Double = 14
    var cornerRadius: Double = 22
    var borderWidth: Double = 0
    var borderColor: String = "#FFFFFF"
    var decoration: DecorationChoice = .none
    var layoutVariant: Int = 0

    // Content
    var text: String = "Stay focused."
    var subtext: String = ""
    var emoji: String = "✨"
    var targetDate: Date = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    var value: Double = 3
    var goal: Double = 8
    var habits: [String] = ["Water", "Read", "Walk", "Stretch"]
    var photoFiles: [String] = []
    var isBuiltIn = false

    var shownBackgroundColors: [Color] { bgColors.map { Color(hex: $0) } }
}

enum AuraFamily: String, Codable, CaseIterable, Identifiable, Hashable {
    case small, medium, large, lockCircular, lockRectangular, lockInline
    var id: String { rawValue }
    var title: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        case .lockCircular: "Lock · Circular"
        case .lockRectangular: "Lock · Rectangular"
        case .lockInline: "Lock · Inline"
        }
    }
    var isLock: Bool { self == .lockCircular || self == .lockRectangular || self == .lockInline }
    /// Point sizes on a standard 6.1" iPhone.
    var size: CGSize {
        switch self {
        case .small: CGSize(width: 158, height: 158)
        case .medium: CGSize(width: 338, height: 158)
        case .large: CGSize(width: 338, height: 354)
        case .lockCircular: CGSize(width: 76, height: 76)
        case .lockRectangular: CGSize(width: 172, height: 76)
        case .lockInline: CGSize(width: 257, height: 26)
        }
    }
}

/// Dynamic bits that vary per render (not part of the design).
struct WidgetContext {
    var date: Date = Date()
    var batteryLevel: Double? = 0.76
    var batteryCharging = false
    var habitsDone: Set<String> = []
    var fitnessValue: Double?
    var interactive = false
}

// MARK: - Interactive state (works with or without an App Group)
enum WidgetState {
    private static func dayKey(_ d: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: d)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }
    static func habitsDone(_ d: Date = Date()) -> Set<String> {
        Set(SharedStore.defaults.stringArray(forKey: "habits.\(dayKey(d))") ?? [])
    }
    static func toggleHabit(_ name: String) {
        var s = habitsDone(); if s.contains(name) { s.remove(name) } else { s.insert(name) }
        SharedStore.defaults.set(Array(s), forKey: "habits.\(dayKey())")
    }
    static func fitness(_ d: Date = Date()) -> Double? {
        let k = "fitness.\(dayKey(d))"
        return SharedStore.defaults.object(forKey: k) as? Double
    }
    static func addFitness(_ delta: Double, base: Double) {
        let k = "fitness.\(dayKey())"
        let cur = (SharedStore.defaults.object(forKey: k) as? Double) ?? base
        SharedStore.defaults.set(max(0, cur + delta), forKey: k)
    }
}
