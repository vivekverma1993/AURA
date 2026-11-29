import SwiftUI

struct WallpaperCollection: Identifiable, Hashable {
    let id: String, title: String, subtitle: String
    let wallpapers: [WallpaperSpec]
    let themes: [ThemeDefinition]
}

struct DiscoverView: View {
    @Environment(LibraryStore.self) private var store
    @State private var showSettings = false
    @State private var editingWidget: WidgetDesign?

    private var all: [WallpaperSpec] { BuiltInContent.wallpapers }
    private var trending: [WallpaperSpec] { ["wp.cyb-city", "wp.amo-violet", "wp.spc-nebula", "wp.gls-frost", "wp.nat-dusk", "wp.ret-synth", "wp.ani-moon", "wp.lux-gold", "wp.neo-aurora", "wp.grd-mesh"].compactMap { id in all.first { $0.id == id } } }

    private var collections: [WallpaperCollection] {
        [
            .init(id: "seasonal", title: "Seasons", subtitle: "Four moods for the year", wallpapers: all.filter { ["wp.nat-dusk", "wp.nat-alpine", "wp.ani-sakura", "wp.ret-sunset"].contains($0.id) }, themes: BuiltInContent.tagged(.seasonal)),
            .init(id: "minimal", title: "Quiet Minimal", subtitle: "Calm, spare, intentional", wallpapers: all.filter { $0.category == .minimalist }, themes: BuiltInContent.tagged(.minimal)),
            .init(id: "amoled", title: "True Black", subtitle: "Battery-friendly AMOLED", wallpapers: all.filter { $0.category == .amoled }, themes: BuiltInContent.tagged(.amoled)),
            .init(id: "neon", title: "After Dark", subtitle: "Neon, cyberpunk & synthwave", wallpapers: all.filter { [.neon, .cyberpunk, .retro].contains($0.category) }, themes: BuiltInContent.themes.filter { ["theme.neonCyber", "theme.retroSynthwave"].contains($0.id) }),
        ]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xxl) {
                    header
                    featured
                    trendingSection
                    widgetsSection
                    collectionsSection
                    themeRow(title: "Seasonal themes", subtitle: "Fresh for the season", themes: BuiltInContent.tagged(.seasonal))
                    minimalSection
                    amoledSection
                    combos
                    recents
                }
                .padding(.vertical, Space.s).padding(.bottom, Space.xl)
            }
            .background(AuraBackdrop())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $editingWidget) { WidgetEditorView(initial: $0) }
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day()).font(.ui(.footnote, weight: .semibold)).foregroundStyle(.secondary).textCase(.uppercase)
                Text("Aura").font(.display(.largeTitle)).accessibilityAddTraits(.isHeader)
                Text("Design your iPhone.").font(.ui(.title3)).foregroundStyle(.secondary)
            }
            Spacer()
            Button { showSettings = true } label: { Image(systemName: "gearshape").font(.title3).padding(12).glass(radius: 22) }.accessibilityLabel("Settings").accessibilityIdentifier("discover.settings")
        }.padding(.horizontal, Space.screen).padding(.top, Space.m)
    }

    private var featured: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionHeader(title: "Featured themes", subtitle: "Hand-built, fully editable")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(BuiltInContent.tagged(.featured)) { t in
                        NavigationLink { ThemeDetailView(themeID: t.id) } label: { FeaturedThemeCard(theme: t) }.buttonStyle(ScaleButtonStyle(scale: 0.97))
                    }
                }.scrollTargetLayout().padding(.horizontal, Space.screen)
            }.scrollTargetBehavior(.viewAligned)
        }
    }

    private var trendingSection: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionHeader(title: "Trending wallpapers")
            wallpaperRow(trending)
        }
    }

    private func wallpaperRow(_ list: [WallpaperSpec], width: CGFloat = 140) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 12) {
                ForEach(list) { w in NavigationLink { WallpaperDetailView(spec: w) } label: { WallpaperCard(spec: w, isFavorite: store.isFavorite(wallpaper: w.id), width: width) }.buttonStyle(ScaleButtonStyle()) }
            }.padding(.horizontal, Space.screen)
        }
    }

    private var widgetsSection: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionHeader(title: "Recommended widgets", subtitle: "Tap to make it yours")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(BuiltInContent.widgetShowcase.prefix(9)) { d in
                        Button { var c = d; c.id = UUID().uuidString; c.isBuiltIn = false; editingWidget = c } label: {
                            VStack(alignment: .leading, spacing: 6) { FittedWidgetPreview(design: d, family: .small, width: 144); Text(d.kind.title).font(.ui(.caption, weight: .semibold)).foregroundStyle(.secondary) }
                        }.buttonStyle(ScaleButtonStyle()).accessibilityLabel("\(d.kind.title) widget. Customize")
                    }
                }.padding(.horizontal, Space.screen)
            }
        }
    }

    private var collectionsSection: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionHeader(title: "Recently added collections")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 14) {
                    ForEach(collections) { c in
                        NavigationLink { CollectionView(collection: c) } label: { CollectionCard(collection: c) }.buttonStyle(ScaleButtonStyle(scale: 0.97))
                    }
                }.padding(.horizontal, Space.screen)
            }
        }
    }

    private func themeRow(title: String, subtitle: String? = nil, themes: [ThemeDefinition]) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionHeader(title: title, subtitle: subtitle)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(themes) { t in NavigationLink { ThemeDetailView(themeID: t.id) } label: { ThemeCard(theme: t).frame(width: 172) }.buttonStyle(ScaleButtonStyle()) }
                }.padding(.horizontal, Space.screen)
            }
        }
    }

    private var minimalSection: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionHeader(title: "Minimalist collection", subtitle: "Space to breathe")
            wallpaperRow(all.filter { $0.category == .minimalist } + all.filter { $0.id == "wp.theme.japaneseZen.lock" }, width: 120)
        }
    }

    private var amoledSection: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionHeader(title: "AMOLED collection", subtitle: "Black pixels are off pixels")
            wallpaperRow(all.filter { $0.category == .amoled }, width: 120)
        }
    }

    private var combos: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionHeader(title: "Popular combinations", subtitle: "Wallpaper + icons + widget")
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 14) {
                    ForEach(BuiltInContent.tagged(.popular)) { t in NavigationLink { ThemeDetailView(themeID: t.id) } label: { ComboCard(theme: t) }.buttonStyle(ScaleButtonStyle(scale: 0.97)) }
                }.padding(.horizontal, Space.screen)
            }
        }
    }

    @ViewBuilder private var recents: some View {
        let items = store.recents.prefix(10)
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: Space.m) {
                SectionHeader(title: "Recently viewed", actionTitle: "Clear") { store.clearRecents() }
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 12) {
                        ForEach(Array(items)) { r in
                            switch r.kind {
                            case .wallpaper:
                                if let w = store.wallpaper(id: r.itemID) {
                                    NavigationLink { WallpaperDetailView(spec: w) } label: { WallpaperCard(spec: w, width: 100, showTitle: false) }.buttonStyle(ScaleButtonStyle())
                                }
                            case .theme:
                                if let t = store.theme(id: r.itemID) {
                                    NavigationLink { ThemeDetailView(themeID: t.id) } label: { WallpaperCard(spec: t.homeWallpaper, width: 100, showTitle: false) }.buttonStyle(ScaleButtonStyle())
                                }
                            case .widget:
                                if let d = store.userWidgets.first(where: { $0.id == r.itemID }) {
                                    NavigationLink { WidgetEditorView(initial: d) } label: {
                                        FittedWidgetPreview(design: d, family: .small, width: 100)
                                    }.buttonStyle(ScaleButtonStyle())
                                }
                            case .iconPack:
                                if let p = store.allIconPacks.first(where: { $0.id == r.itemID }) {
                                    NavigationLink { IconPackEditorView(initial: p) } label: {
                                        AppIconGrid(pack: p, columns: 4, iconSize: 22).frame(width: 100, height: 100)
                                            .padding(8).background(Color.surface(.dark).opacity(0.55), in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                                    }.buttonStyle(ScaleButtonStyle())
                                }
                            }
                        }
                    }.padding(.horizontal, Space.screen)
                }
            }
        }
    }
}

struct FeaturedThemeCard: View {
    let theme: ThemeDefinition
    var body: some View {
        ZStack(alignment: .topLeading) {
            WallpaperImageView(spec: theme.homeWallpaper, pixelWidth: 300).blur(radius: 24).scaleEffect(1.3).overlay(Color.black.opacity(0.3))
            PhoneMockup(screen: .home, wallpaper: theme.homeWallpaper, pack: theme.iconPack, widgets: theme.widgets, width: 150)
                .rotationEffect(.degrees(4), anchor: .topLeading).offset(x: 168, y: 26)
            PhoneMockup(screen: .lock, wallpaper: theme.lockWallpaper, pack: theme.iconPack, widgets: theme.widgets, textColor: Color(hex: theme.swatch(4)), fontDesign: theme.fontDesign.design, width: 128)
                .rotationEffect(.degrees(-4), anchor: .topLeading).offset(x: 20, y: 170)
            VStack(alignment: .leading, spacing: 4) {
                Text(theme.name).font(.display(.title2)).foregroundStyle(.white)
                Text(theme.tagline).font(.ui(.footnote)).foregroundStyle(.white.opacity(0.85)).lineLimit(3)
            }.padding(18).frame(width: 170, alignment: .leading)
        }
        .frame(width: 322, height: 380, alignment: .topLeading).clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(.white.opacity(0.12)))
        .accessibilityElement(children: .ignore).accessibilityLabel("Featured theme \(theme.name). \(theme.tagline)")
    }
}

struct CollectionCard: View {
    let collection: WallpaperCollection
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            HStack(spacing: -34) {
                ForEach(Array(collection.wallpapers.prefix(3).enumerated()), id: \.offset) { i, w in
                    WallpaperImageView(spec: w, pixelWidth: 200).frame(width: 96, height: 208).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.2))).rotationEffect(.degrees(Double(i - 1) * 6)).offset(y: CGFloat(abs(i - 1)) * 8).zIndex(i == 1 ? 1 : 0)
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.top, 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(collection.title).font(.display(.headline)); Text("\(collection.wallpapers.count) wallpapers · \(collection.themes.count) themes").font(.ui(.caption)).foregroundStyle(.secondary)
            }.padding(16)
        }
        .frame(width: 250, height: 300).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.1)))
        .foregroundStyle(.primary)
        .accessibilityElement(children: .ignore).accessibilityLabel("\(collection.title) collection. \(collection.subtitle)")
    }
}

struct ComboCard: View {
    let theme: ThemeDefinition
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .bottomLeading) {
                WallpaperImageView(spec: theme.homeWallpaper, pixelWidth: 300).frame(width: 260, height: 130).clipped()
                HStack(spacing: 8) {
                    ForEach(["phone", "safari", "messages", "camera"], id: \.self) { id in
                        let app = AppCatalog.app(id) ?? AppCatalog.apps[0]
                        Image(uiImage: IconRenderer.cached(app: app, pack: theme.iconPack, size: 120)).resizable().frame(width: 40, height: 40)
                    }
                }.padding(10)
            }.clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) { Text(theme.name).font(.display(.headline)); Text("Wallpaper · \(theme.iconPack.style.fill.title) icons").font(.ui(.caption)).foregroundStyle(.secondary) }
                Spacer()
                if let w = theme.widgets.first { FittedWidgetPreview(design: w, family: .small, width: 62) }
            }
        }
        .padding(12).frame(width: 284).background(Color.surface(.dark).opacity(0.6), in: RoundedRectangle(cornerRadius: 28, style: .continuous)).foregroundStyle(.primary)
        .accessibilityElement(children: .ignore).accessibilityLabel("Combination: \(theme.name)")
    }
}

struct CollectionView: View {
    let collection: WallpaperCollection
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                Text(collection.subtitle).font(.ui(.subheadline)).foregroundStyle(.secondary).padding(.horizontal, Space.screen)
                if !collection.themes.isEmpty {
                    SectionHeader(title: "Themes")
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 220), spacing: Space.m, alignment: .top)], spacing: Space.l) {
                        ForEach(collection.themes) { t in NavigationLink { ThemeDetailView(themeID: t.id) } label: { ThemeCard(theme: t) }.buttonStyle(ScaleButtonStyle()) }
                    }.padding(.horizontal, Space.screen)
                }
                if !collection.wallpapers.isEmpty {
                    SectionHeader(title: "Wallpapers")
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 108, maximum: 180), spacing: Space.m)], spacing: Space.m) {
                        ForEach(collection.wallpapers) { w in NavigationLink { WallpaperDetailView(spec: w) } label: { WallpaperCard(spec: w) }.buttonStyle(ScaleButtonStyle()) }
                    }.padding(.horizontal, Space.screen)
                }
            }.padding(.vertical)
        }.background(AuraBackdrop()).navigationTitle(collection.title).navigationBarTitleDisplayMode(.large)
    }
}
