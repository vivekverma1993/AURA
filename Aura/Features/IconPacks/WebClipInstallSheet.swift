import SwiftUI

/// Installs all chosen icons in one go as Web Clips via a configuration profile.
struct WebClipInstallSheet: View {
    let pack: IconPackSpec
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var selected = Set(AppCatalog.apps.map(\.id))
    @State private var busy = false
    @State private var started = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    if started { nextSteps } else { intro }
                    FormCard(title: "Icons to add (\(selected.count))") {
                        ForEach(AppCatalog.apps) { app in
                            let t = IconProfile.target(for: app)
                            Toggle(isOn: Binding(get: { selected.contains(app.id) }, set: { on in if on { selected.insert(app.id) } else { selected.remove(app.id) } })) {
                                HStack(spacing: 12) {
                                    Image(uiImage: IconRenderer.cached(app: app, pack: pack, size: 120)).resizable().frame(width: 38, height: 38)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(app.name).font(.ui(.body, weight: .semibold))
                                        if !t.reliable { Text("May open the app without its main screen").font(.ui(.caption)).foregroundStyle(.orange) }
                                    }
                                }
                            }
                        }
                    }
                    if let error { Label(error, systemImage: "exclamationmark.triangle.fill").font(.ui(.footnote)).foregroundStyle(.orange) }
                    PrimaryButton(title: busy ? "Preparing…" : started ? "Open profile again" : "Create profile", symbol: "square.and.arrow.down.on.square") { start() }
                        .disabled(busy || selected.isEmpty).accessibilityIdentifier("webclip.start")
                }.padding(Space.screen)
            }
            .background(AuraBackdrop()).navigationTitle("Install icons").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    private var intro: some View {
        FormCard(title: "One install instead of 18 shortcuts") {
            Text("Aura makes a profile with your icons as Home Screen Web Clips and hands it to Safari. You approve it once in Settings.").font(.ui(.subheadline))
            Label("iOS will say the profile is “Not Signed” — that’s expected for a profile made on your own phone.", systemImage: "exclamationmark.shield").font(.ui(.footnote)).foregroundStyle(.secondary)
            Label("Tapping an icon opens the app through a brief Safari flash. Original app icons stay until you remove them from the Home Screen.", systemImage: "info.circle").font(.ui(.footnote)).foregroundStyle(.secondary)
        }
    }

    private var nextSteps: some View {
        FormCard(title: "Finish in Settings") {
            ForEach(Array(["Safari asks to download a configuration profile — tap Allow.", "Open Settings › Profile Downloaded (top of the Settings app) — or General › VPN & Device Management.", "Tap Install, enter your passcode, Install again.", "Icons appear on your Home Screen (swipe to the last page). Remove the original icons you’re replacing: touch & hold › Remove App › Remove from Home Screen."].enumerated()), id: \.offset) { i, s in
                HStack(alignment: .top, spacing: 12) { Text("\(i + 1)").font(.ui(.caption, weight: .bold)).frame(width: 24, height: 24).background(Color.auraAccent.opacity(0.25), in: Circle()); Text(s).font(.ui(.subheadline)) }
            }
            Text("To remove later: Settings › General › VPN & Device Management › the Aura profile › Remove Profile.").font(.ui(.footnote)).foregroundStyle(.secondary)
        }
    }

    private func start() {
        busy = true; error = nil
        Task {
            defer { busy = false }
            do {
                let apps = AppCatalog.apps.filter { selected.contains($0.id) }
                let data = try await Task.detached { try IconProfile.build(pack: pack, apps: apps) }.value
                let url = try await LocalProfileServer.shared.serve(data)
                var bg = UIBackgroundTaskIdentifier.invalid
                bg = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bg) }
                started = true
                let opened = await UIApplication.shared.open(url)
                if !opened { error = "Couldn’t open Safari." } else { Haptics.success() }
                DispatchQueue.main.asyncAfter(deadline: .now() + 20) { UIApplication.shared.endBackgroundTask(bg) }
            } catch { Haptics.warning(); self.error = error.localizedDescription }
        }
    }
}
