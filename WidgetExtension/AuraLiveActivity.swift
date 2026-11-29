import WidgetKit
import SwiftUI
import ActivityKit

struct AuraLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AuraActivityAttributes.self) { context in
            LockScreenView(attributes: context.attributes, state: context.state)
                .activityBackgroundTint(Color(hex: "#101018"))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let accent = Color(hex: context.attributes.accentHex)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    PixelPetView(pet: PixelPet(rawValue: context.attributes.petID) ?? .cat, mood: context.state.petMood, color: accent).frame(width: 44, height: 40)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.state.startDate...context.state.endDate, countsDown: true)
                        .monospacedDigit().font(.title2.bold()).foregroundStyle(accent).frame(maxWidth: 90, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.center) { Text(context.attributes.title).font(.headline).lineLimit(1) }
                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(timerInterval: context.state.startDate...context.state.endDate, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                        .tint(accent)
                }
            } compactLeading: {
                Image(systemName: context.attributes.mode.symbol).foregroundStyle(accent)
            } compactTrailing: {
                Text(timerInterval: context.state.startDate...context.state.endDate, countsDown: true).monospacedDigit().frame(maxWidth: 52)
            } minimal: {
                Image(systemName: context.attributes.mode.symbol).foregroundStyle(accent)
            }
        }
    }
}

private struct LockScreenView: View {
    let attributes: AuraActivityAttributes
    let state: AuraActivityAttributes.ContentState
    var body: some View {
        let accent = Color(hex: attributes.accentHex)
        HStack(spacing: 14) {
            PixelPetView(pet: PixelPet(rawValue: attributes.petID) ?? .cat, mood: state.petMood, color: accent).frame(width: 60, height: 52)
            VStack(alignment: .leading, spacing: 4) {
                Label(attributes.title, systemImage: attributes.mode.symbol).font(.headline)
                Text(timerInterval: state.startDate...state.endDate, countsDown: true).font(.system(size: 34, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(accent)
                ProgressView(timerInterval: state.startDate...state.endDate, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }.tint(accent)
            }
        }
        .padding(16)
    }
}
