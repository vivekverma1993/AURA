import AppIntents
import WidgetKit

#if APP_GROUP
struct SavedDesignEntity: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Saved Design")
    static var defaultQuery = SavedDesignQuery()
    var id: String
    var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct SavedDesignQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [SavedDesignEntity] {
        SharedStore.readDesigns().filter { identifiers.contains($0.id) }.map { SavedDesignEntity(id: $0.id, name: $0.name) }
    }
    func suggestedEntities() async throws -> [SavedDesignEntity] {
        // Cap + sort so the picker stays usable with many theme widgets mirrored.
        SharedStore.readDesigns()
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            .prefix(40)
            .map { SavedDesignEntity(id: $0.id, name: $0.name) }
    }
}
#endif

/// Every visual option is an intent parameter, so customization works without a shared App Group.
struct AuraWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Customize Widget"
    static var description = IntentDescription("Pick a style, then fine-tune colors, font and content.")

    #if APP_GROUP
    @Parameter(title: "Saved Design") var savedDesign: SavedDesignEntity?
    #endif
    @Parameter(title: "Style", default: .midnightBlack) var preset: PresetChoice
    @Parameter(title: "Background Color (hex)") var backgroundHex: String?
    @Parameter(title: "Second Background Color (hex)") var backgroundHex2: String?
    @Parameter(title: "Text Color (hex)") var textHex: String?
    @Parameter(title: "Accent Color (hex)") var accentHex: String?
    @Parameter(title: "Font") var font: FontDesignChoice?
    @Parameter(title: "Text Size (%)") var sizePercent: Int?
    @Parameter(title: "Alignment") var alignment: AlignChoice?
    @Parameter(title: "Padding") var padding: Int?
    @Parameter(title: "Border Width") var borderWidth: Int?
    @Parameter(title: "Decoration") var decoration: DecorationChoice?
    @Parameter(title: "Background Opacity (%)") var opacityPercent: Int?
    @Parameter(title: "Layout (0–2)") var layout: Int?
    @Parameter(title: "Text") var text: String?
    @Parameter(title: "Subtitle / Author") var subtext: String?
    @Parameter(title: "Emoji") var emoji: String?
    @Parameter(title: "Date") var date: Date?
    @Parameter(title: "Value") var value: Int?
    @Parameter(title: "Goal") var goal: Int?
    @Parameter(title: "Habits (comma separated)") var habits: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Style: \(\.$preset)") {
            \.$text; \.$subtext; \.$emoji; \.$date; \.$value; \.$goal; \.$habits
            \.$backgroundHex; \.$backgroundHex2; \.$textHex; \.$accentHex
            \.$font; \.$sizePercent; \.$alignment; \.$padding; \.$borderWidth; \.$decoration; \.$opacityPercent; \.$layout
        }
    }

    func design(defaultKind: WidgetKind) -> WidgetDesign {
        #if APP_GROUP
        if let id = savedDesign?.id, var saved = SharedStore.readDesigns().first(where: { $0.id == id }) {
            // Never let a Saved Design swap the registered widget kind (would show Habits UI in a Clock slot).
            saved.kind = defaultKind
            return saved
        }
        #endif
        var d = WidgetDesign.make(kind: defaultKind, preset: preset)
        if let backgroundHex { d.bgMode = .gradient; d.bgColors[0] = backgroundHex.normalizedHex(d.bgColors[0]) ; if backgroundHex2 == nil { d.bgColors[1] = d.bgColors[0] } }
        if let backgroundHex2 { d.bgColors[1] = backgroundHex2.normalizedHex(d.bgColors[1]) }
        if let textHex { d.textColor = textHex.normalizedHex(d.textColor) }
        if let accentHex { d.accentColor = accentHex.normalizedHex(d.accentColor) }
        if let font { d.fontDesign = font }
        if let sizePercent { d.fontScale = Double(min(160, max(60, sizePercent))) / 100 }
        if let alignment { d.alignment = alignment }
        if let padding { d.padding = Double(min(32, max(0, padding))) }
        if let borderWidth { d.borderWidth = Double(min(8, max(0, borderWidth))) }
        if let decoration { d.decoration = decoration }
        if let opacityPercent { d.opacity = Double(min(100, max(10, opacityPercent))) / 100 }
        if let layout { d.layoutVariant = min(2, max(0, layout)) }
        if let text { d.text = text }
        if let subtext { d.subtext = subtext }
        if let emoji, !emoji.isEmpty { d.emoji = emoji }
        if let date { d.targetDate = date }
        if let value { d.value = Double(value) }
        if let goal { d.goal = Double(max(1, goal)) }
        if let habits {
            let list = habits.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if !list.isEmpty { d.habits = list }
        }
        return d
    }
}

extension String {
    func normalizedHex(_ fallback: String) -> String {
        let s = trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "#", with: "")
        guard [3, 6, 8].contains(s.count), s.allSatisfy(\.isHexDigit) else { return fallback }
        return "#" + s
    }
}
