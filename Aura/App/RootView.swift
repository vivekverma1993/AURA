import SwiftUI

enum AuraTab: String, CaseIterable, Identifiable {
    case discover, wallpapers, widgets, themes, studio
    var id: String { rawValue }
    var title: String { switch self { case .discover: "Discover"; case .wallpapers: "Wallpapers"; case .widgets: "Widgets"; case .themes: "Themes"; case .studio: "My Studio" } }
    var symbol: String { switch self { case .discover: "sparkles"; case .wallpapers: "photo.stack"; case .widgets: "square.grid.2x2"; case .themes: "paintpalette"; case .studio: "wand.and.stars" } }
}

@MainActor
@Observable final class Router {
    var tab: AuraTab = AuraTab(rawValue: UserDefaults.standard.string(forKey: "auraTab") ?? "") ?? .discover {
        didSet { UserDefaults.standard.set(tab.rawValue, forKey: "auraTab") }
    }
    var importMessage: String?
}

struct RootView: View {
    @Environment(LibraryStore.self) private var store
    @State private var router = Router()

    var body: some View {
        TabView(selection: $router.tab) {
            DiscoverView().tag(AuraTab.discover).toolbar(.hidden, for: .tabBar)
            WallpapersView().tag(AuraTab.wallpapers).toolbar(.hidden, for: .tabBar)
            WidgetsView().tag(AuraTab.widgets).toolbar(.hidden, for: .tabBar)
            ThemesView().tag(AuraTab.themes).toolbar(.hidden, for: .tabBar)
            StudioView().tag(AuraTab.studio).toolbar(.hidden, for: .tabBar)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { AuraTabBar(selection: $router.tab) }
        .environment(router)
        .onOpenURL { url in
            guard url.pathExtension.lowercased() == "auratheme" else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let theme = try ThemePackage.import(Data(contentsOf: url))
                store.saveTheme(theme)
                router.tab = .studio
                router.importMessage = "Imported “\(theme.name)”"
                Haptics.success()
            } catch { router.importMessage = error.localizedDescription }
        }
        .onAppear {
            if let err = store.loadError { router.importMessage = err }
            else if store.lastSaveFailed { router.importMessage = "Last save failed — free up storage and try again." }
        }
        .toast(Binding(get: { router.importMessage }, set: { router.importMessage = $0 }))
    }
}

struct AuraTabBar: View {
    @Binding var selection: AuraTab
    @Namespace private var ns
    @Environment(\.dynamicTypeSize) private var dts
    @ScaledMetric(relativeTo: .caption2) private var iconSize: CGFloat = 19
    @ScaledMetric(relativeTo: .caption2) private var labelSize: CGFloat = 10

    private var compact: Bool { dts >= .accessibility3 }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(AuraTab.allCases) { tab in
                Button {
                    guard selection != tab else { return }
                    Haptics.select()
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) { selection = tab }
                } label: {
                    VStack(spacing: compact ? 0 : 3) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: min(iconSize, 26), weight: selection == tab ? .semibold : .regular))
                            .symbolVariant(selection == tab ? .fill : .none)
                        if !compact {
                            Text(tab.title)
                                .font(.system(size: min(labelSize, 13), weight: .semibold, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                        }
                    }
                    .foregroundStyle(selection == tab ? Color.primary : Color.secondary)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background {
                        if selection == tab {
                            Capsule().fill(Color.primary.opacity(0.12)).matchedGeometryEffect(id: "pill", in: ns)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(selection == tab ? [.isSelected, .isButton] : .isButton)
                .accessibilityValue(selection == tab ? "Selected" : "Not selected")
                .accessibilityIdentifier("tab.\(tab.rawValue)")
            }
        }
        .padding(5)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.25), radius: 16, y: 6)
        .padding(.horizontal, Space.l).padding(.bottom, 4).padding(.top, 6)
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
    }
}
