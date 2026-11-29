import SwiftUI
import PhotosUI

enum WallpaperFilter: Hashable {
    case all, favorites, mine, category(WallpaperCategory)
}

struct WallpapersView: View {
    @Environment(LibraryStore.self) private var store
    @State private var search = ""
    @State private var filter: WallpaperFilter = .all
    @State private var pickerItem: PhotosPickerItem?
    @State private var newSpec: WallpaperSpec?
    @State private var loadingPhoto = false

    private var results: [WallpaperSpec] {
        var list = store.allWallpapers
        switch filter {
        case .all: break
        case .favorites: list = list.filter { store.isFavorite(wallpaper: $0.id) }
        case .mine: list = store.userWallpapers
        case .category(let c): list = list.filter { $0.category == c }
        }
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        if !q.isEmpty { list = list.filter { $0.name.lowercased().contains(q) || $0.category.title.lowercased().contains(q) || $0.style.title.lowercased().contains(q) } }
        return list
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Chip(title: "All", selected: filter == .all) { filter = .all }
                            Chip(title: "Favorites", symbol: "heart.fill", selected: filter == .favorites) { filter = .favorites }
                            Chip(title: "Mine", symbol: "person.fill", selected: filter == .mine) { filter = .mine }
                            ForEach(WallpaperCategory.allCases) { c in Chip(title: c.title, symbol: c.symbol, selected: filter == .category(c)) { filter = .category(c) } }
                        }.padding(.horizontal, Space.screen)
                    }
                    if results.isEmpty {
                        EmptyStateView(symbol: filter == .favorites ? "heart" : "photo.on.rectangle.angled",
                                       title: filter == .favorites ? "No favorites yet" : filter == .mine ? "Nothing created yet" : "No matches",
                                       message: filter == .favorites ? "Tap the heart on any wallpaper to keep it here." : filter == .mine ? "Generate a wallpaper or import one of your photos." : "Try a different search or category.",
                                       actionTitle: filter == .mine ? "Generate wallpaper" : nil,
                                       action: filter == .mine ? { newSpec = Self.freshSpec() } : nil)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 108, maximum: 180), spacing: Space.m)], spacing: Space.m) {
                            ForEach(results) { spec in
                                NavigationLink { WallpaperDetailView(spec: spec) } label: { WallpaperCard(spec: spec, isFavorite: store.isFavorite(wallpaper: spec.id)) }
                                    .buttonStyle(ScaleButtonStyle())
                                    .accessibilityIdentifier("wallpaper.\(spec.id)")
                            }
                        }.padding(.horizontal, Space.screen)
                    }
                }
                .padding(.vertical, Space.s)
            }
            .background(AuraBackdrop())
            .navigationTitle("Wallpapers")
            .searchable(text: $search, prompt: "Search wallpapers")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { newSpec = Self.freshSpec() } label: { Label("Generate new", systemImage: "wand.and.stars") }
                        PhotosPicker(selection: $pickerItem, matching: .images) { Label("Import photo", systemImage: "photo.badge.plus") }
                    } label: { Image(systemName: "plus.circle.fill").font(.title3).frame(minWidth: 44, minHeight: 44) }
                    .accessibilityLabel("Add wallpaper").accessibilityIdentifier("wallpapers.add")
                }
            }
            .navigationDestination(item: $newSpec) { spec in WallpaperEditorView(initial: spec) }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task {
                    loadingPhoto = true; defer { loadingPhoto = false; pickerItem = nil }
                    guard let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) else {
                        Haptics.warning(); return
                    }
                    guard let file = store.importImage(img) else {
                        Haptics.warning(); return
                    }
                    var s = WallpaperSpec(name: "My Photo", category: .abstract, style: .photo, colors: PaletteExtractor.extract(from: img, count: 3))
                    s.photoFile = file
                    newSpec = s
                }
            }
            .overlay { if loadingPhoto { ProgressView().controlSize(.large).padding(30).glass() } }
        }
    }

    static func freshSpec() -> WallpaperSpec {
        let palette = ThemeGenerator.randomPalette(seed: Int.random(in: 1...99999))
        var s = WallpaperSpec(name: "New Wallpaper", category: .gradient, style: .mesh, colors: palette)
        s.seed = Int.random(in: 1...9999)
        return s
    }
}

// MARK: - Detail
struct WallpaperDetailView: View {
    let spec: WallpaperSpec
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var mode = 0
    @State private var editing: WallpaperSpec?
    @State private var share: ShareItem?
    @State private var message: String?
    @State private var showGuide = false
    @State private var busy = false

    var body: some View {
        ScrollView {
            VStack(spacing: Space.l) {
                Picker("Preview", selection: $mode) { Text("Wallpaper").tag(0); Text("Home").tag(1); Text("Lock").tag(2) }
                    .pickerStyle(.segmented).padding(.horizontal, Space.screen)
                Group {
                    switch mode {
                    case 1: PhoneMockup(screen: .home, wallpaper: spec, pack: BuiltInContent.themes[3].iconPack, widgets: Array(BuiltInContent.widgetShowcase.prefix(2)), width: 260)
                    case 2: PhoneMockup(screen: .lock, wallpaper: spec, pack: BuiltInContent.themes[3].iconPack, widgets: [BuiltInContent.widgetShowcase[2], BuiltInContent.widgetShowcase[5]], width: 260)
                    default:
                        WallpaperImageView(spec: spec, pixelWidth: 600).aspectRatio(0.4615, contentMode: .fit).frame(width: 260)
                            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous)).shadow(color: .black.opacity(0.35), radius: 18, y: 10)
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: mode)
                VStack(spacing: 6) {
                    Text(spec.name).font(.display(.title2))
                    Text("\(spec.category.title) · \(spec.style.title)").font(.ui(.subheadline)).foregroundStyle(.secondary)
                }
                VStack(spacing: 10) {
                    PrimaryButton(title: busy ? "Rendering…" : "Save to Photos", symbol: "square.and.arrow.down") { savePhotos() }.disabled(busy)
                    HStack(spacing: 10) {
                        PrimaryButton(title: "Customize", symbol: "slider.horizontal.3", prominent: false) { var c = spec; if spec.isBuiltIn { c.id = UUID().uuidString; c.name += " Edit" }; editing = c }
                        PrimaryButton(title: "Share", symbol: "square.and.arrow.up", prominent: false) { sharePNG() }
                    }
                    PrimaryButton(title: "How to set as wallpaper", symbol: "questionmark.circle", prominent: false) { showGuide = true }
                    Text("iOS doesn’t let apps change your wallpaper. Save it, then set it from Photos or Settings.").font(.ui(.footnote)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }.padding(.horizontal, Space.screen)
            }.padding(.vertical)
        }
        .background(AuraBackdrop())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { store.toggleFavorite(wallpaper: spec.id); Haptics.success() } label: {
                    Image(systemName: store.isFavorite(wallpaper: spec.id) ? "heart.fill" : "heart").foregroundStyle(store.isFavorite(wallpaper: spec.id) ? .pink : .primary)
                }.accessibilityLabel(store.isFavorite(wallpaper: spec.id) ? "Remove favorite" : "Add favorite")
            }
            if !spec.isBuiltIn {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) { store.deleteWallpaper(id: spec.id); dismiss() } label: { Image(systemName: "trash") }.accessibilityLabel("Delete wallpaper")
                }
            }
        }
        .navigationDestination(item: $editing) { WallpaperEditorView(initial: $0) }
        .sheet(isPresented: $showGuide) { GuidesView(topic: .wallpaper) }
        .shareSheet(item: $share)
        .toast($message)
        .onAppear { store.markViewed(.wallpaper, id: spec.id) }
    }

    private func savePhotos() {
        busy = true
        Task {
            defer { busy = false }
            let img = await WallpaperExport.image(for: spec, device: store.preferences.exportDevice)
            do { try await PhotoLibrary.save(img); Haptics.success(); message = "Saved \(Int(img.size.width))×\(Int(img.size.height)) to Photos" }
            catch { Haptics.warning(); message = error.localizedDescription }
        }
    }

    private func sharePNG() {
        Task {
            let img = await WallpaperExport.image(for: spec, device: store.preferences.exportDevice)
            if let url = ExportFiles.writePNG(img, name: spec.name) { share = ShareItem(url: url) }
            else { Haptics.warning(); message = "Couldn’t prepare the PNG for sharing" }
        }
    }
}
