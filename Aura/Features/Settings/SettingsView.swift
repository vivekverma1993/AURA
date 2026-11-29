import SwiftUI
import ActivityKit

struct SettingsView: View {
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var guide: GuidesView.Topic?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.l) {
                    FormCard(title: "Appearance") {
                        Picker("Theme", selection: Binding(get: { store.preferences.appearance }, set: { v in store.updatePreferences { $0.appearance = v } })) { ForEach(AppearancePreference.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                        Toggle("Haptic feedback", isOn: Binding(get: { store.preferences.hapticsEnabled }, set: { v in store.updatePreferences { $0.hapticsEnabled = v } }))
                    }
                    FormCard(title: "Default export size") {
                        Picker("Device", selection: Binding(get: { store.preferences.exportDevice }, set: { v in store.updatePreferences { $0.exportDevice = v } })) { ForEach(DeviceResolution.allCases) { Text($0.title).tag($0.rawValue) } }.pickerStyle(.menu)
                        Text("Your screen: \(Int(UIScreen.main.nativeBounds.width))×\(Int(UIScreen.main.nativeBounds.height)) px").font(.ui(.footnote)).foregroundStyle(.secondary)
                    }
                    FormCard(title: "What works on this install") {
                        status("App Group data sharing", SharedStore.isSharedAvailable, SharedStore.isSharedAvailable ? "Widgets can use saved designs & photos" : "Widgets use their own Edit screen")
                        status("Live Activities", ActivityAuthorizationInfo().areActivitiesEnabled, ActivityAuthorizationInfo().areActivitiesEnabled ? "Enabled" : "Off in Settings › Aura or unsupported")
                        status("Offline", true, "No network access is used anywhere")
                        status("Auto-applying wallpapers/icons", false, "Not possible on iOS — Aura guides you instead")
                    }
                    FormCard(title: "Guides") {
                        ForEach(GuidesView.Topic.allCases) { t in
                            Button { guide = t } label: { HStack { Image(systemName: t.symbol).frame(width: 26).foregroundStyle(Color.auraAccent); Text(t.title); Spacer(); Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.tertiary) }.foregroundStyle(.primary).contentShape(Rectangle()) }
                        }
                    }
                    FormCard(title: "Your data") {
                        HStack { Text("Themes"); Spacer(); Text("\(store.userThemes.count)").foregroundStyle(.secondary) }
                        HStack { Text("Wallpapers"); Spacer(); Text("\(store.userWallpapers.count)").foregroundStyle(.secondary) }
                        HStack { Text("Widget designs"); Spacer(); Text("\(store.userWidgets.count)").foregroundStyle(.secondary) }
                        HStack { Text("Icon packs"); Spacer(); Text("\(store.userIconPacks.count)").foregroundStyle(.secondary) }
                        if let err = store.loadError {
                            Label(err, systemImage: "exclamationmark.triangle.fill").font(.ui(.footnote)).foregroundStyle(.orange)
                        }
                        if store.lastSaveFailed {
                            Label("Last save failed — free up storage and open Aura again.", systemImage: "externaldrive.badge.exclamationmark").font(.ui(.footnote)).foregroundStyle(.orange)
                        }
                        Button("Clear recently viewed", role: .destructive) { store.clearRecents() }
                        Text("Stored only on this device. No accounts, analytics or servers.").font(.ui(.footnote)).foregroundStyle(.secondary)
                    }
                    Text("Aura 1.0 · Personal build").font(.ui(.footnote)).foregroundStyle(.tertiary)
                }.padding(Space.screen)
            }
            .background(AuraBackdrop()).navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .sheet(item: $guide) { GuidesView(topic: $0) }
        }
    }

    private func status(_ title: String, _ ok: Bool, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: ok ? "checkmark.circle.fill" : "minus.circle.fill").foregroundStyle(ok ? .green : .orange)
            VStack(alignment: .leading, spacing: 1) { Text(title).font(.ui(.subheadline, weight: .semibold)); Text(detail).font(.ui(.footnote)).foregroundStyle(.secondary) }
        }.accessibilityElement(children: .combine)
    }
}
