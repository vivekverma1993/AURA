import SwiftUI
import ActivityKit

/// Experimental: real ActivityKit Live Activities. Lifecycle and rendering are controlled by iOS.
struct LiveActivityView: View {
    @State private var mode: AuraActivityAttributes.Mode = .focus
    @State private var title = "Deep work"
    @State private var minutes = 25
    @State private var accent = "#7C83FF"
    @State private var pet: PixelPet = .cat
    @State private var mood = 1
    @State private var current: Activity<AuraActivityAttributes>?
    @State private var message: String?
    private let enabled = ActivityAuthorizationInfo().areActivitiesEnabled

    var body: some View {
        ScrollView {
            VStack(spacing: Space.l) {
                if !enabled {
                    FormCard(title: "Unavailable") { Label("Live Activities are turned off or unsupported here. Enable them in Settings › Aura › Live Activities. Everything below is disabled.", systemImage: "exclamationmark.triangle.fill").font(.ui(.subheadline)).foregroundStyle(.orange) }
                }
                FormCard(title: "Preview") {
                    HStack(spacing: 14) {
                        PixelPetView(pet: pet, mood: mood, color: Color(hex: accent)).frame(width: 72, height: 62)
                        VStack(alignment: .leading) {
                            Label(title.isEmpty ? mode.title : title, systemImage: mode.symbol).font(.ui(.headline))
                            Text(String(format: "%d:00", minutes)).font(.system(size: 34, weight: .bold, design: .rounded)).monospacedDigit().foregroundStyle(Color(hex: accent))
                        }
                        Spacer()
                    }.padding(14).background(Color(hex: "#101018"), in: RoundedRectangle(cornerRadius: 24, style: .continuous)).foregroundStyle(.white)
                    Text("The real Live Activity is drawn by iOS from a timer — it counts down on its own without the app running.").font(.ui(.footnote)).foregroundStyle(.secondary)
                }
                Group {
                    FormCard(title: "Activity") {
                        Picker("Type", selection: $mode) { ForEach(AuraActivityAttributes.Mode.allCases, id: \.self) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                        TextField("Title", text: $title).textFieldStyle(.roundedBorder)
                        Picker("Duration", selection: $minutes) { ForEach([1, 5, 10, 15, 25, 45, 60], id: \.self) { Text("\($0) min").tag($0) } }
                        HexColorPicker(title: "Accent", hex: $accent)
                    }
                    FormCard(title: "Pixel companion") {
                        Picker("Pet", selection: $pet) { ForEach(PixelPet.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                        Picker("Mood", selection: $mood) { Text("Sleepy").tag(0); Text("Happy").tag(1); Text("Cheering").tag(2) }.pickerStyle(.segmented)
                        Text("The companion is a static sprite redrawn only when the activity updates — iOS doesn’t allow continuous animation here.").font(.ui(.footnote)).foregroundStyle(.secondary)
                    }
                }
                .disabled(!enabled)
                .opacity(enabled ? 1 : 0.45)
                .accessibilityElement(children: enabled ? .contain : .ignore)
                if current == nil {
                    PrimaryButton(title: "Start Live Activity", symbol: "play.fill") { start() }.disabled(!enabled).opacity(enabled ? 1 : 0.4).accessibilityIdentifier("live.start")
                } else {
                    PrimaryButton(title: "Update companion mood", symbol: "face.smiling") { update() }
                    PrimaryButton(title: "End Live Activity", symbol: "stop.fill", prominent: false) { end() }
                }
            }.padding(Space.screen)
        }
        .background(AuraBackdrop()).navigationTitle("Live Activities").navigationBarTitleDisplayMode(.inline).toast($message)
        .task { await refresh() }
    }

    private func refresh() async {
        for a in Activity<AuraActivityAttributes>.activities where a.content.state.endDate < Date() { await a.end(nil, dismissalPolicy: .immediate) }
        current = Activity<AuraActivityAttributes>.activities.first
    }

    private func start() {
        let now = Date(), end = now.addingTimeInterval(Double(minutes) * 60)
        let attrs = AuraActivityAttributes(title: title.isEmpty ? mode.title : title, mode: mode, accentHex: accent, petID: pet.rawValue)
        let state = AuraActivityAttributes.ContentState(endDate: end, startDate: now, petMood: mood, note: "")
        do {
            current = try Activity.request(attributes: attrs, content: ActivityContent(state: state, staleDate: end), pushType: nil)
            Haptics.success(); message = "Started — check the Lock Screen or Dynamic Island"
        } catch { Haptics.warning(); message = "Couldn’t start: \(error.localizedDescription)" }
    }

    private func update() {
        guard let a = current else { return }
        var s = a.content.state; s.petMood = mood
        Task { await a.update(ActivityContent(state: s, staleDate: s.endDate)); Haptics.success() }
    }

    private func end() {
        guard let a = current else { return }
        Task { await a.end(nil, dismissalPolicy: .immediate); current = nil; Haptics.tap() }
    }
}
