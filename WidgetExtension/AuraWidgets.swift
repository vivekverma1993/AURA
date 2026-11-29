import WidgetKit
import SwiftUI
import UIKit

struct AuraEntry: TimelineEntry {
    let date: Date
    let design: WidgetDesign
    let context: WidgetContext
}

struct AuraProvider: AppIntentTimelineProvider {
    let defaultKind: WidgetKind

    func placeholder(in context: Context) -> AuraEntry {
        AuraEntry(date: .now, design: .make(kind: defaultKind, preset: .midnightBlack), context: WidgetContext())
    }

    func snapshot(for configuration: AuraWidgetIntent, in context: Context) async -> AuraEntry {
        await entry(configuration, at: .now)
    }

    func timeline(for configuration: AuraWidgetIntent, in context: Context) async -> Timeline<AuraEntry> {
        let now = Date()
        let cal = Calendar.current
        let nextMidnight = cal.nextDate(after: now, matching: DateComponents(hour: 0, minute: 1), matchingPolicy: .nextTime) ?? now.addingTimeInterval(3600 * 6)
        let design = configuration.design(defaultKind: defaultKind)
        let battery: (Double?, Bool)?
        if defaultKind == .battery { battery = await readBattery() } else { battery = nil }
        switch defaultKind {
        case .digitalClock:
            // Layout 0 uses system-driven Text(date, style: .time) and only needs a daily refresh.
            if design.layoutVariant == 0 {
                return Timeline(entries: [await entry(configuration, at: now, design: design, battery: battery)], policy: .after(nextMidnight))
            }
            fallthrough
        case .analogClock:
            // Minute-level entries; the system may coalesce these under its refresh budget.
            let start = cal.date(bySetting: .second, value: 0, of: now) ?? now
            var entries: [AuraEntry] = []
            for i in 0..<30 { entries.append(await entry(configuration, at: start.addingTimeInterval(Double(i) * 60), design: design, battery: battery)) }
            return Timeline(entries: entries, policy: .atEnd)
        case .progress, .battery:
            var entries: [AuraEntry] = []
            for i in 0..<8 { entries.append(await entry(configuration, at: now.addingTimeInterval(Double(i) * 1800), design: design, battery: battery)) }
            return Timeline(entries: entries, policy: .atEnd)
        default:
            return Timeline(entries: [await entry(configuration, at: now, design: design, battery: battery)], policy: .after(nextMidnight))
        }
    }

    private func entry(_ cfg: AuraWidgetIntent, at date: Date, design: WidgetDesign? = nil, battery: (Double?, Bool)? = nil) async -> AuraEntry {
        let design = design ?? cfg.design(defaultKind: defaultKind)
        var ctx = WidgetContext(date: date)
        ctx.habitsDone = WidgetState.habitsDone()
        ctx.fitnessValue = WidgetState.fitness()
        ctx.interactive = true
        if design.kind == .battery {
            let sample: (Double?, Bool)
            if let battery { sample = battery } else { sample = await readBattery() }
            ctx.batteryLevel = sample.0
            ctx.batteryCharging = sample.1
        }
        return AuraEntry(date: date, design: design, context: ctx)
    }

    private func readBattery() async -> (Double?, Bool) {
        await MainActor.run {
            UIDevice.current.isBatteryMonitoringEnabled = true
            let level = UIDevice.current.batteryLevel
            let state = UIDevice.current.batteryState
            return (level < 0 ? nil : Double(level), state == .charging || state == .full)
        }
    }
}

struct AuraWidgetView: View {
    let entry: AuraEntry
    @Environment(\.widgetFamily) private var widgetFamily

    private var family: AuraFamily {
        switch widgetFamily {
        case .systemSmall: .small
        case .systemMedium: .medium
        case .systemLarge: .large
        case .accessoryCircular: .lockCircular
        case .accessoryRectangular: .lockRectangular
        case .accessoryInline: .lockInline
        default: .small
        }
    }

    var body: some View {
        var ctx = entry.context
        ctx.date = entry.date
        return WidgetCanvas(design: entry.design, family: family, context: ctx)
            .containerBackground(for: .widget) {
                if family.isLock { Color.clear } else { WidgetBackgroundView(design: entry.design) }
            }
    }
}

protocol KindMarker { static var value: WidgetKind { get } }
enum DigitalClockK: KindMarker { static let value = WidgetKind.digitalClock }
enum AnalogClockK: KindMarker { static let value = WidgetKind.analogClock }
enum DateK: KindMarker { static let value = WidgetKind.date }
enum CalendarK: KindMarker { static let value = WidgetKind.calendar }
enum PhotoK: KindMarker { static let value = WidgetKind.photo }
enum CollageK: KindMarker { static let value = WidgetKind.collage }
enum CountdownK: KindMarker { static let value = WidgetKind.countdown }
enum QuoteK: KindMarker { static let value = WidgetKind.quote }
enum HabitsK: KindMarker { static let value = WidgetKind.habits }
enum ProgressK: KindMarker { static let value = WidgetKind.progress }
enum BatteryK: KindMarker { static let value = WidgetKind.battery }
enum TextK: KindMarker { static let value = WidgetKind.text }
enum EmojiK: KindMarker { static let value = WidgetKind.emoji }
enum NoteK: KindMarker { static let value = WidgetKind.note }
enum FitnessK: KindMarker { static let value = WidgetKind.fitness }

struct AuraWidget<K: KindMarker>: Widget {
    var defaultKind: WidgetKind { K.value }
    var kind: String { "aura.\(defaultKind.rawValue)" }

    var body: some WidgetConfiguration {
        let name: String = "Aura " + defaultKind.title
        let blurb: String = "Customizable " + defaultKind.title.lowercased() + ". Long-press the widget → Edit Widget to restyle."
        return AppIntentConfiguration(kind: kind, intent: AuraWidgetIntent.self, provider: AuraProvider(defaultKind: defaultKind)) { entry in
            AuraWidgetView(entry: entry)
        }
        .configurationDisplayName(name)
        .description(blurb)
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}
