import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct PickedPhoto: Identifiable, Hashable {
    let id = UUID(); let image: UIImage
    static func == (l: PickedPhoto, r: PickedPhoto) -> Bool { l.id == r.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

struct StudioView: View {
    @Environment(LibraryStore.self) private var store
    @Environment(Router.self) private var router
    @State private var editingTheme: ThemeDefinition?
    @State private var editingWallpaper: WallpaperSpec?
    @State private var editingWidget: WidgetDesign?
    @State private var editingPack: IconPackSpec?
    @State private var picked: PickedPhoto?
    @State private var photoItem: PhotosPickerItem?
    @State private var showImporter = false
    @State private var showSettings = false
    @State private var section = 0
    @State private var share: ShareItem?
    @State private var message: String?
    @State private var guide: GuidesView.Topic?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Make something that’s yours.").font(.display(.title)).fixedSize(horizontal: false, vertical: true)
                        Text("Everything you create stays editable and stored on this iPhone.").font(.ui(.subheadline)).foregroundStyle(.secondary)
                    }.padding(.horizontal, Space.screen)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        action("New theme", "paintpalette.fill", .indigo) { editingTheme = Self.blankTheme() }
                        action("Randomize", "dice.fill", .pink) { Haptics.success(); editingTheme = ThemeGenerator.randomTheme() }
                        PhotosPicker(selection: $photoItem, matching: .images) { actionLabel("From a photo", "eyedropper.full", .orange) }.buttonStyle(ScaleButtonStyle()).accessibilityIdentifier("studio.fromPhoto")
                        action("Wallpaper", "wand.and.stars", .teal) { editingWallpaper = WallpapersView.freshSpec() }
                        action("Widget", "square.grid.2x2.fill", .green) { editingWidget = WidgetDesign.make(kind: .digitalClock, preset: .midnightBlack, name: "New Widget") }
                        action("Icon pack", "app.fill", .purple) { editingPack = IconPackSpec(name: "New Icon Pack", style: BuiltInContent.themes[0].iconPack.style) }
                        action("Import theme", "square.and.arrow.down.fill", .blue) { showImporter = true }
                        action("Guides", "book.fill", .gray) { guide = .themes }
                    }.padding(.horizontal, Space.screen)

                    VStack(alignment: .leading, spacing: Space.m) {
                        SectionHeader(title: "My creations")
                        Picker("Type", selection: $section) { Text("Themes").tag(0); Text("Wallpapers").tag(1); Text("Widgets").tag(2); Text("Icons").tag(3) }.pickerStyle(.segmented).padding(.horizontal, Space.screen)
                        creations
                    }
                }.padding(.vertical, Space.s)
            }
            .background(AuraBackdrop())
            .navigationTitle("My Studio")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { showSettings = true } label: { Image(systemName: "gearshape") }.accessibilityLabel("Settings").accessibilityIdentifier("studio.settings") } }
            .navigationDestination(item: $editingTheme) { ThemeEditorView(initial: $0) }
            .navigationDestination(item: $editingWallpaper) { WallpaperEditorView(initial: $0) }
            .navigationDestination(item: $editingWidget) { WidgetEditorView(initial: $0) }
            .navigationDestination(item: $editingPack) { IconPackEditorView(initial: $0) }
            .navigationDestination(item: $picked) { PaletteExtractionView(photo: $0) }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(item: $guide) { GuidesView(topic: $0) }
            .shareSheet(item: $share)
            .toast($message)
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.auraTheme, .json]) { result in
                switch result {
                case .success(let url):
                    let scoped = url.startAccessingSecurityScopedResource(); defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    do { let t = try ThemePackage.import(Data(contentsOf: url)); store.saveTheme(t); section = 0; Haptics.success(); message = "Imported “\(t.name)”" }
                    catch { Haptics.warning(); message = error.localizedDescription }
                case .failure(let e): message = e.localizedDescription
                }
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    defer { photoItem = nil }
                    guard let d = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: d) else {
                        Haptics.warning(); message = "Couldn’t load that photo"; return
                    }
                    picked = PickedPhoto(image: img)
                }
            }
            .onAppear {
                if let err = store.loadError { message = err }
            }
        }
    }

    // MARK: Pieces
    private func actionLabel(_ title: String, _ symbol: String, _ tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 18, weight: .semibold)).foregroundStyle(tint).frame(width: 36, height: 36).background(tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            Text(title).font(.ui(.subheadline, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .padding(12).frame(maxWidth: .infinity, minHeight: 60).foregroundStyle(.primary)
        .background(Color.surface(.dark).opacity(0.55), in: RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).strokeBorder(Color.primary.opacity(0.07)))
    }
    private func action(_ title: String, _ symbol: String, _ tint: Color, _ run: @escaping () -> Void) -> some View {
        Button { Haptics.tap(); run() } label: { actionLabel(title, symbol, tint) }.buttonStyle(ScaleButtonStyle()).accessibilityIdentifier("studio.\(title)")
    }

    @ViewBuilder private var creations: some View {
        switch section {
        case 0:
            if store.userThemes.isEmpty { EmptyStateView(symbol: "paintpalette", title: "No themes yet", message: "Start from scratch, randomize one, or build it from a photo’s colors.", actionTitle: "Randomize") { editingTheme = ThemeGenerator.randomTheme() } }
            else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 220), spacing: Space.m, alignment: .top)], spacing: Space.l) {
                    ForEach(store.userThemes) { t in
                        NavigationLink { ThemeDetailView(themeID: t.id) } label: { ThemeCard(theme: t, favorite: store.isFavorite(theme: t.id)) }.buttonStyle(ScaleButtonStyle())
                            .contextMenu {
                                Button { editingTheme = t } label: { Label("Edit", systemImage: "slider.horizontal.3") }
                                Button { store.saveTheme(t.duplicated()); Haptics.success() } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                                Button { if let u = ThemePackage.exportFile(t) { share = ShareItem(url: u) } } label: { Label("Export", systemImage: "square.and.arrow.up") }
                                Button(role: .destructive) { store.deleteTheme(id: t.id) } label: { Label("Delete", systemImage: "trash") }
                            }
                    }
                }.padding(.horizontal, Space.screen)
            }
        case 1:
            if store.userWallpapers.isEmpty { EmptyStateView(symbol: "photo.on.rectangle.angled", title: "No wallpapers yet", message: "Generate one procedurally or import a photo.", actionTitle: "Generate") { editingWallpaper = WallpapersView.freshSpec() } }
            else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 108, maximum: 180), spacing: Space.m)], spacing: Space.m) {
                    ForEach(store.userWallpapers) { w in
                        NavigationLink { WallpaperDetailView(spec: w) } label: { WallpaperCard(spec: w, isFavorite: store.isFavorite(wallpaper: w.id)) }.buttonStyle(ScaleButtonStyle())
                            .contextMenu {
                                Button { editingWallpaper = w } label: { Label("Edit", systemImage: "slider.horizontal.3") }
                                Button { var c = w; c.id = UUID().uuidString; c.name += " Copy"; store.saveWallpaper(c) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                                Button(role: .destructive) { store.deleteWallpaper(id: w.id) } label: { Label("Delete", systemImage: "trash") }
                            }
                    }
                }.padding(.horizontal, Space.screen)
            }
        case 2:
            if store.userWidgets.isEmpty { EmptyStateView(symbol: "square.dashed", title: "No widget designs", message: "Design a widget and preview it at every size.", actionTitle: "Design widget") { editingWidget = WidgetDesign.make(kind: .digitalClock, preset: .midnightBlack, name: "New Widget") } }
            else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)], spacing: 18) {
                    ForEach(store.userWidgets) { d in
                        Button { editingWidget = d } label: { VStack(alignment: .leading, spacing: 6) { FittedWidgetPreview(design: d, family: .small, width: 156); Text(d.name).font(.ui(.subheadline, weight: .semibold)).lineLimit(1) }.frame(maxWidth: .infinity, alignment: .leading) }
                            .buttonStyle(ScaleButtonStyle()).foregroundStyle(.primary)
                            .contextMenu {
                                Button { var c = d; c.id = UUID().uuidString; c.name += " Copy"; store.saveWidget(c) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                                Button(role: .destructive) { store.deleteWidget(id: d.id) } label: { Label("Delete", systemImage: "trash") }
                            }
                    }
                }.padding(.horizontal, Space.screen)
            }
        default:
            if store.userIconPacks.isEmpty { EmptyStateView(symbol: "app.dashed", title: "No icon packs yet", message: "Design matching icons for 18 popular apps.", actionTitle: "New icon pack") { editingPack = IconPackSpec(name: "New Icon Pack", style: BuiltInContent.themes[0].iconPack.style) } }
            else {
                ForEach(store.userIconPacks) { p in
                    Button { editingPack = p } label: {
                        VStack(alignment: .leading, spacing: 10) { Text(p.name).font(.display(.headline)); AppIconGrid(pack: p, columns: 9, iconSize: 32) }.padding(Space.l).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.surface(.dark).opacity(0.6), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    }.buttonStyle(ScaleButtonStyle(scale: 0.98)).foregroundStyle(.primary).padding(.horizontal, Space.screen)
                    .contextMenu {
                        Button { var c = p; c.id = UUID().uuidString; c.name += " Copy"; store.saveIconPack(c) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                        Button(role: .destructive) { store.deleteIconPack(id: p.id) } label: { Label("Delete", systemImage: "trash") }
                    }
                }
            }
        }
    }

    static func blankTheme() -> ThemeDefinition {
        var t = ThemeGenerator.make(fromPalette: ["#0B0B12", "#1B1B2F", "#7C83FF", "#FF7AC6", "#F2F2F7"], name: "New Theme", seed: Int.random(in: 1...9999))
        t.tagline = "Made in My Studio"
        return t
    }
}

// MARK: - Palette from photo
struct PaletteExtractionView: View {
    let photo: PickedPhoto
    @Environment(LibraryStore.self) private var store
    @State private var colors: [String] = []
    @State private var theme: ThemeDefinition?
    @State private var wallpaper: WallpaperSpec?

    var body: some View {
        ScrollView {
            VStack(spacing: Space.l) {
                Image(uiImage: photo.image).resizable().scaledToFill().frame(height: 260).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous)).accessibilityLabel("Selected photo")
                FormCard(title: "Extracted palette") {
                    PaletteStrip(colors: colors, height: 56)
                    ForEach(colors.indices, id: \.self) { i in HexColorPicker(title: "Color \(i + 1)", hex: $colors[i]) }
                    Text("Tweak any color — the theme is generated from this palette.").font(.ui(.footnote)).foregroundStyle(.secondary)
                }
                PrimaryButton(title: "Generate coordinated theme", symbol: "wand.and.stars") {
                    var t = ThemeGenerator.make(fromPalette: colors, name: ThemeGenerator.randomName(seed: Int.random(in: 1...9999)), seed: Int.random(in: 1...9999)); t.tagline = "From your photo"; theme = t
                }
                PrimaryButton(title: "Use the photo as a wallpaper", symbol: "photo", prominent: false) {
                    if let f = store.importImage(photo.image) { var s = WallpaperSpec(name: "My Photo", category: .abstract, style: .photo, colors: colors); s.photoFile = f; wallpaper = s }
                }
            }.padding(Space.screen)
        }
        .background(AuraBackdrop()).navigationTitle("Palette").navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $theme) { ThemeEditorView(initial: $0) }
        .navigationDestination(item: $wallpaper) { WallpaperEditorView(initial: $0) }
        .task { if colors.isEmpty { let img = photo.image; colors = await Task.detached { PaletteExtractor.extract(from: img, count: 5) }.value } }
    }
}

// MARK: - Theme editor
struct ThemeEditorView: View {
    let initial: ThemeDefinition
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var t: ThemeDefinition
    @State private var message: String?

    init(initial: ThemeDefinition) { self.initial = initial; _t = State(initialValue: initial) }

    var body: some View {
        ScrollView {
            VStack(spacing: Space.l) {
                HStack(alignment: .top, spacing: -18) {
                    PhoneMockup(screen: .home, wallpaper: t.homeWallpaper, pack: t.iconPack, widgets: t.widgets, width: 170)
                    PhoneMockup(screen: .lock, wallpaper: t.lockWallpaper, pack: t.iconPack, widgets: t.widgets.filter { $0.kind != .photo }, textColor: Color(hex: t.swatch(4)), fontDesign: t.fontDesign.design, width: 170).offset(y: 24)
                }.padding(.bottom, 26)
                FormCard(title: "Identity") {
                    TextField("Theme name", text: $t.name).textFieldStyle(.roundedBorder).accessibilityIdentifier("themeEditor.name")
                    TextField("Tagline", text: $t.tagline).textFieldStyle(.roundedBorder)
                    Picker("Font", selection: $t.fontDesign) { ForEach(FontDesignChoice.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                }
                FormCard(title: "Palette") {
                    let names = ["Background", "Surface", "Primary", "Accent", "Text"]
                    ForEach(0..<5, id: \.self) { i in HexColorPicker(title: names[i], hex: $t.palette[i]) }
                    PaletteStrip(colors: t.palette, height: 14)
                    HStack {
                        Button { coordinate() } label: { Label("Re-coordinate from palette", systemImage: "wand.and.stars") }.buttonStyle(.bordered)
                        Button { reroll() } label: { Label("Shuffle", systemImage: "dice") }.buttonStyle(.bordered)
                    }
                    Text("Re-coordinating rebuilds wallpapers, icons and widgets from these colors. Anything you edit afterwards stays yours.").font(.ui(.footnote)).foregroundStyle(.secondary)
                }
                FormCard(title: "Wallpapers") {
                    NavigationLink { WallpaperEditorView(initial: t.homeWallpaper, onSave: { t.homeWallpaper = $0 }) } label: { rowLabel("Home screen wallpaper", "iphone") }
                    NavigationLink { WallpaperEditorView(initial: t.lockWallpaper, onSave: { t.lockWallpaper = $0 }) } label: { rowLabel("Lock screen wallpaper", "lock.iphone") }
                }
                FormCard(title: "Icons") {
                    NavigationLink { IconPackEditorView(initial: t.iconPack, onSave: { t.iconPack = $0 }) } label: { rowLabel("Edit icon pack", "app.fill") }
                    AppIconGrid(pack: t.iconPack, columns: 9, iconSize: 30)
                }
                FormCard(title: "Widgets") {
                    ForEach(t.widgets.indices, id: \.self) { i in
                        HStack {
                            NavigationLink { WidgetEditorView(initial: t.widgets[i], onSave: { t.widgets[i] = $0 }) } label: { rowLabel(t.widgets[i].kind.title, t.widgets[i].kind.symbol) }
                            Button(role: .destructive) { t.widgets.remove(at: i) } label: { Image(systemName: "minus.circle.fill") }.accessibilityLabel("Remove \(t.widgets[i].kind.title)")
                        }
                    }
                    Menu { ForEach(WidgetKind.allCases) { k in Button { var d = WidgetDesign.make(kind: k, preset: .midnightBlack, name: "\(t.name) · \(k.title)"); d.bgColors = [t.swatch(0), t.swatch(1)]; d.textColor = t.swatch(4); d.accentColor = t.swatch(2); d.fontDesign = t.fontDesign; t.widgets.append(d) } label: { Label(k.title, systemImage: k.symbol) } } } label: { Label("Add widget", systemImage: "plus.circle") }
                }
            }.padding(Space.screen)
        }
        .background(AuraBackdrop(tint: Color(hex: t.swatch(2))))
        .navigationTitle(t.name).navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Save") { store.saveTheme(t); Haptics.success(); dismiss() }.fontWeight(.semibold).accessibilityIdentifier("themeEditor.save") } }
        .toast($message)
    }

    private func rowLabel(_ title: String, _ symbol: String) -> some View {
        HStack { Image(systemName: symbol).frame(width: 26).foregroundStyle(Color.auraAccent); Text(title).font(.ui(.body)); Spacer(); Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.tertiary) }.contentShape(Rectangle()).foregroundStyle(.primary)
    }

    private func coordinate() {
        var n = ThemeGenerator.make(fromPalette: t.palette, name: t.name, seed: Int.random(in: 1...9999))
        n.id = t.id; n.tagline = t.tagline; n.createdAt = t.createdAt; n.palette = t.palette
        t = n; Haptics.success()
    }
    private func reroll() {
        let seed = Int.random(in: 1...1_000_000)
        var n = ThemeGenerator.make(fromPalette: ThemeGenerator.randomPalette(seed: seed), name: t.name, seed: seed)
        n.id = t.id; n.tagline = t.tagline; n.createdAt = t.createdAt
        t = n; Haptics.success()
    }
}
