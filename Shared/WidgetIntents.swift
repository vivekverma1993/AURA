import AppIntents
import WidgetKit

/// Interactive widget button: toggles one habit for today. State lives in `SharedStore.defaults`,
/// which is the App Group when available and the widget's own sandbox otherwise.
struct ToggleHabitIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Habit"
    static var isDiscoverable = false

    @Parameter(title: "Habit") var habit: String

    init() {}
    init(habit: String) { self.habit = habit }

    func perform() async throws -> some IntentResult {
        WidgetState.toggleHabit(habit)
        WidgetCenter.shared.reloadTimelines(ofKind: "aura.habits")
        return .result()
    }
}

struct AdjustFitnessIntent: AppIntent {
    static var title: LocalizedStringResource = "Add to Fitness Goal"
    static var isDiscoverable = false

    @Parameter(title: "Amount") var amount: Double
    @Parameter(title: "Starting Value") var base: Double

    init() {}
    init(amount: Double, base: Double) { self.amount = amount; self.base = base }

    func perform() async throws -> some IntentResult {
        WidgetState.addFitness(amount, base: base)
        WidgetCenter.shared.reloadTimelines(ofKind: "aura.fitness")
        return .result()
    }
}
