import ActivityKit
import Foundation

struct AuraActivityAttributes: ActivityAttributes {
    enum Mode: String, Codable, CaseIterable, Hashable {
        case countdown, focus, workout
        var title: String { rawValue.capitalized }
        var symbol: String { switch self { case .countdown: "hourglass"; case .focus: "brain.head.profile"; case .workout: "figure.run" } }
    }
    struct ContentState: Codable, Hashable {
        var endDate: Date
        var startDate: Date
        var petMood: Int          // 0 sleepy, 1 happy, 2 cheering
        var note: String
    }
    var title: String
    var mode: Mode
    var accentHex: String
    var petID: Int
}
