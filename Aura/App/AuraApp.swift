import SwiftUI

@main
struct AuraApp: App {
    @State private var store = LibraryStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(scheme)
                .tint(.auraAccent)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { store.reloadIfNeeded() }
                    else { _ = store.saveNow() }
                }
        }
    }

    private var scheme: ColorScheme? {
        switch store.preferences.appearance { case .system: nil; case .light: .light; case .dark: .dark }
    }
}
