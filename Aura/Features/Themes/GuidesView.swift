import SwiftUI

struct GuidesView: View {
    enum Topic: String, CaseIterable, Identifiable {
        case wallpaper, widgets, lockWidgets, icons, themes
        var id: String { rawValue }
        var title: String { switch self { case .wallpaper: "Set a wallpaper"; case .widgets: "Add home screen widgets"; case .lockWidgets: "Add lock screen widgets"; case .icons: "Custom icons with Shortcuts"; case .themes: "Import & export themes" } }
        var symbol: String { switch self { case .wallpaper: "photo"; case .widgets: "square.grid.2x2"; case .lockWidgets: "lock.rectangle"; case .icons: "app.badge"; case .themes: "square.and.arrow.up.on.square" } }
        var steps: [String] {
            switch self {
            case .wallpaper: [
                "Save the wallpaper to Photos from Aura.",
                "Open Settings › Wallpaper › Add New Wallpaper › Photos and choose the image.",
                "Drag/pinch to adjust, then tap Add.",
                "Choose “Set as Wallpaper Pair” to use it for both screens, or “Customize Home Screen” to set a different image.",
                "Tip: turn off Perspective Zoom (the ⋯ button) so the image isn’t cropped by parallax."]
            case .widgets: [
                "Touch and hold an empty area of the Home Screen until the icons jiggle.",
                "Tap the + button (top-left), then search for “Aura”.",
                "Pick a widget and size, tap Add Widget, then Done.",
                "To restyle: touch and hold the widget › Edit Widget. Choose a Style, then override colors (hex like #FF7AC6), font, size, padding, border and content.",
                "Habit and fitness widgets have buttons you can tap right on the Home Screen — no need to open the app.",
                "Widgets refresh on the system’s schedule; Aura doesn’t force real-time updates."]
            case .lockWidgets: [
                "Wake your iPhone and touch and hold the Lock Screen.",
                "Tap Customize › Lock Screen.",
                "Tap the widget area under the clock (or the date line) and choose Aura.",
                "Pick circular, rectangular or inline widgets. Lock Screen widgets are tinted by iOS, so only content and layout apply — not custom colors.",
                "Tap Done."]
            case .icons: [
                "Open the Shortcuts app and tap + to create a new shortcut.",
                "Add the action “Open App” and choose the app (e.g. Safari).",
                "Tap the shortcut’s name at the top › Add to Home Screen.",
                "Tap the icon next to the name › Choose Photo (or Choose File) and select the matching icon exported from Aura.",
                "Rename the shortcut to the app’s name, then tap Add.",
                "Move the original app icon to the App Library (touch and hold › Remove App › Remove from Home Screen) so only your custom icon remains.",
                "Note: a short Shortcuts banner appears when you launch a custom icon — an iOS limitation."]
            case .themes: [
                "Export: open a theme › Export theme file. Share or save the .auratheme file to Files, AirDrop or Messages.",
                "Import: in My Studio tap Import theme and pick a .auratheme file — or open the file from Files and choose Aura.",
                "Imported themes become new editable copies; nothing is overwritten.",
                "Photos used by the theme travel inside the file."]
            }
        }
    }

    @State var topic: Topic
    @Environment(\.dismiss) private var dismiss
    init(topic: Topic) { _topic = State(initialValue: topic) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Space.s) { ForEach(Topic.allCases) { t in Chip(title: t.title, symbol: t.symbol, selected: topic == t) { withAnimation(.snappy) { topic = t } } } }
                    }
                    ForEach(Array(topic.steps.enumerated()), id: \.offset) { i, s in
                        HStack(alignment: .top, spacing: 14) {
                            Text("\(i + 1)").font(.ui(.subheadline, weight: .bold)).frame(width: 28, height: 28).background(Color.auraAccent.opacity(0.25), in: Circle())
                            Text(s).font(.ui(.body)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Text("Aura never modifies system settings. Everything above is done by you through standard iOS screens.").font(.ui(.footnote)).foregroundStyle(.secondary).padding(.top, Space.s)
                }.padding(Space.screen)
            }
            .background(AuraBackdrop()).navigationTitle(topic.title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}
