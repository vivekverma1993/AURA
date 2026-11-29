import SwiftUI

struct ThemeCard: View {
    let theme: ThemeDefinition
    var favorite = false
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                LinearGradient(colors: [Color(hex: theme.swatch(0)), Color(hex: theme.swatch(1))], startPoint: .topLeading, endPoint: .bottomTrailing)
                HStack(alignment: .top, spacing: -30) {
                    PhoneMockup(screen: .home, wallpaper: theme.homeWallpaper, pack: theme.iconPack, widgets: theme.widgets, width: 92)
                    PhoneMockup(screen: .lock, wallpaper: theme.lockWallpaper, pack: theme.iconPack, widgets: theme.widgets.filter { $0.kind != .photo }, textColor: Color(hex: theme.swatch(4)), fontDesign: theme.fontDesign.design, width: 92).offset(y: 20)
                }
                .padding(.top, 18).frame(maxHeight: .infinity, alignment: .top)
            }
            .frame(height: 200).clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(alignment: .topTrailing) { if favorite { Image(systemName: "heart.fill").foregroundStyle(.pink).padding(8).background(.ultraThinMaterial, in: Circle()).padding(8) } }
            VStack(alignment: .leading, spacing: 2) {
                Text(theme.name).font(.display(.headline)).lineLimit(1)
                Text(theme.tagline).font(.ui(.caption)).foregroundStyle(.secondary).lineLimit(2)
            }.padding(.horizontal, 2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(theme.name) theme. \(theme.tagline)")
    }
}

struct ThemesView: View {
    @Environment(LibraryStore.self) private var store
    @State private var section = 0
    @State private var tag: ThemeTag?
    @State private var editingPack: IconPackSpec?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    Picker("Section", selection: $section) { Text("Themes").tag(0); Text("Icon Packs").tag(1) }.pickerStyle(.segmented).padding(.horizontal, Space.screen)
                    if section == 0 { themes } else { packs }
                }.padding(.vertical, Space.s)
            }
            .background(AuraBackdrop())
            .navigationTitle(section == 0 ? "Themes" : "Icon Packs")
            .navigationDestination(item: $editingPack) { IconPackEditorView(initial: $0) }
        }
    }

    private var filtered: [ThemeDefinition] {
        store.allThemes.filter { theme in
            guard let tag else { return true }
            return theme.tags.contains(tag)
        }
    }

    @ViewBuilder private var themes: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Chip(title: "All", selected: tag == nil) { tag = nil }
                ForEach(ThemeTag.allCases, id: \.self) { t in Chip(title: t.title, selected: tag == t) { tag = t } }
            }.padding(.horizontal, Space.screen)
        }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 220), spacing: Space.m, alignment: .top)], spacing: Space.l) {
            ForEach(filtered) { t in
                NavigationLink { ThemeDetailView(themeID: t.id) } label: { ThemeCard(theme: t, favorite: store.isFavorite(theme: t.id)) }
                    .buttonStyle(ScaleButtonStyle()).accessibilityIdentifier("theme.\(t.id)")
            }
        }.padding(.horizontal, Space.screen)
    }

    @ViewBuilder private var packs: some View {
        Text("Generate matching icons for 18 popular apps, then install them with Shortcuts.").font(.ui(.subheadline)).foregroundStyle(.secondary).padding(.horizontal, Space.screen)
        PrimaryButton(title: "New icon pack", symbol: "plus") { editingPack = IconPackSpec(name: "New Icon Pack", style: BuiltInContent.themes[0].iconPack.style) }.padding(.horizontal, Space.screen)
        ForEach(store.allIconPacks) { pack in
            Button {
                var p = pack; if p.isBuiltIn { p.id = UUID().uuidString; p.isBuiltIn = false }
                editingPack = p
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack { Text(pack.name).font(.display(.headline)); Spacer(); if !pack.isBuiltIn { Text("Mine").font(.ui(.caption, weight: .bold)).padding(.horizontal, 8).padding(.vertical, 3).background(Color.auraAccent.opacity(0.2), in: Capsule()) } }
                    AppIconGrid(pack: pack, columns: 9, iconSize: 32)
                }
                .padding(Space.l).background(Color.surface(.dark).opacity(0.6), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .foregroundStyle(.primary)
            }
            .buttonStyle(ScaleButtonStyle(scale: 0.98)).padding(.horizontal, Space.screen)
        }
    }
}

// MARK: - Detail
struct ThemeDetailView: View {
    let themeID: String
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    @State private var editingTheme: ThemeDefinition?
    @State private var share: ShareItem?
    @State private var message: String?
    @State private var guide: GuidesView.Topic?
    @State private var widgetToEdit: WidgetDesign?
    @State private var busy = false
    @State private var webClipPack: IconPackSpec?

    private var theme: ThemeDefinition? { store.theme(id: themeID) }

    var body: some View {
        Group {
            if let theme { content(theme) } else { EmptyStateView(symbol: "questionmark.folder", title: "Theme not found", message: "It may have been deleted.") }
        }
        .background(AuraBackdrop(tint: Color(hex: theme?.swatch(2) ?? "#7C83FF")))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $editingTheme) { ThemeEditorView(initial: $0) }
        .navigationDestination(item: $widgetToEdit) { WidgetEditorView(initial: $0) }
        .sheet(item: $guide) { GuidesView(topic: $0) }
        .sheet(item: $webClipPack) { WebClipInstallSheet(pack: $0) }
        .shareSheet(item: $share)
        .toast($message)
        .onAppear { store.markViewed(.theme, id: themeID) }
    }

    private func content(_ t: ThemeDefinition) -> some View {
        ScrollView {
            VStack(spacing: Space.xl) {
                VStack(spacing: Space.s) {
                    TabView(selection: $page) {
                        PhoneMockup(screen: .home, wallpaper: t.homeWallpaper, pack: t.iconPack, widgets: t.widgets, width: 250).tag(0)
                        PhoneMockup(screen: .lock, wallpaper: t.lockWallpaper, pack: t.iconPack, widgets: t.widgets.filter { $0.kind != .photo }, textColor: Color(hex: t.swatch(4)), fontDesign: t.fontDesign.design, width: 250).tag(1)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .always)).frame(height: 590)
                    Text(page == 0 ? "Home screen" : "Lock screen").font(.ui(.footnote, weight: .semibold)).foregroundStyle(.secondary)
                }
                VStack(spacing: 6) {
                    Text(t.name).font(.display(.largeTitle)).multilineTextAlignment(.center)
                    Text(t.tagline).font(.ui(.subheadline)).foregroundStyle(.secondary)
                    PaletteStrip(colors: t.palette, height: 12).frame(width: 180).padding(.top, 6)
                }
                HStack(spacing: 10) {
                    PrimaryButton(title: store.isFavorite(theme: t.id) ? "Favorited" : "Favorite", symbol: store.isFavorite(theme: t.id) ? "heart.fill" : "heart", prominent: false) { store.toggleFavorite(theme: t.id) }
                    PrimaryButton(title: t.isBuiltIn ? "Make a copy" : "Edit", symbol: t.isBuiltIn ? "plus.square.on.square" : "slider.horizontal.3") { editingTheme = t.isBuiltIn ? t.duplicated() : t }
                }.padding(.horizontal, Space.screen)

                VStack(alignment: .leading, spacing: Space.m) {
                    SectionHeader(title: "Install this theme", subtitle: "Aura can’t apply themes automatically — iOS doesn’t allow it. Follow these steps.")
                    InstallChecklist(theme: t, busy: $busy, message: $message, guide: $guide, share: $share).padding(.horizontal, Space.screen)
                }

                VStack(alignment: .leading, spacing: Space.m) {
                    SectionHeader(title: "Icons", subtitle: "18 apps", actionTitle: "Export all") { exportIcons(t) }
                    AppIconGrid(pack: t.iconPack, columns: 6, iconSize: 48).padding(.horizontal, Space.screen)
                    PrimaryButton(title: "Install icons on Home Screen", symbol: "square.and.arrow.down.on.square", prominent: false) { webClipPack = t.iconPack }
                        .padding(.horizontal, Space.screen).accessibilityIdentifier("theme.installIcons")
                }
                VStack(alignment: .leading, spacing: Space.m) {
                    SectionHeader(title: "Matching widgets")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 14) {
                            ForEach(t.widgets) { w in
                                Button { var c = w; c.id = UUID().uuidString; c.isBuiltIn = false; widgetToEdit = c } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        FittedWidgetPreview(design: w, family: .small, width: 140)
                                        Text(w.kind.title).font(.ui(.caption, weight: .semibold)).foregroundStyle(.secondary)
                                    }
                                }.buttonStyle(ScaleButtonStyle())
                            }
                        }.padding(.horizontal, Space.screen)
                    }
                }
                Button { if let url = ThemePackage.exportFile(t) { share = ShareItem(url: url) } } label: { Label("Export theme file (.auratheme)", systemImage: "square.and.arrow.up") }
                    .buttonStyle(.bordered).padding(.bottom, Space.xl)
            }
        }
    }

    private func exportIcons(_ t: ThemeDefinition) {
        guard let url = ExportFiles.iconPackZip(pack: t.iconPack) else { message = "Couldn’t create the icon archive"; return }
        share = ShareItem(url: url)
    }
}

// MARK: - Checklist
struct InstallChecklist: View {
    let theme: ThemeDefinition
    @Binding var busy: Bool
    @Binding var message: String?
    @Binding var guide: GuidesView.Topic?
    @Binding var share: ShareItem?
    @Environment(LibraryStore.self) private var store
    @Environment(\.openURL) private var openURL
    @State private var installedFolder: URL?

    private struct Step { let title: String; let detail: String; let action: (title: String, run: () -> Void)? }

    private var steps: [Step] {
        [
            Step(title: "Save the home screen wallpaper", detail: "Adds a full-resolution image to Photos.", action: ("Save", { save(theme.homeWallpaper) })),
            Step(title: "Save the lock screen wallpaper", detail: "Adds the matching lock screen image to Photos.", action: ("Save", { save(theme.lockWallpaper) })),
            Step(title: "Set both wallpapers", detail: "Settings › Wallpaper › Add New Wallpaper › Photos. Pick each image, then choose Set as Wallpaper Pair.", action: ("Guide", { guide = .wallpaper })),
            Step(title: "Export the icon pack", detail: "Saves a zip of 18 icons you can open in Files.", action: ("Export", { if let u = ExportFiles.iconPackZip(pack: theme.iconPack) { share = ShareItem(url: u) } })),
            Step(title: "Create Shortcuts for the apps you want", detail: "Each custom icon is a Shortcut that opens the real app.", action: ("Guide", { guide = .icons })),
            Step(title: "Add the matching widgets", detail: "Long-press the home screen › + › Aura. Use Edit Widget to match: \(theme.widgets.first.map { "style “\($0.name.components(separatedBy: " · ").first ?? theme.name)”" } ?? "").", action: ("Guide", { guide = .widgets })),
            Step(title: "Add lock screen widgets", detail: "Long-press the lock screen › Customize › Add widgets.", action: ("Guide", { guide = .lockWidgets })),
        ]
    }

    var body: some View {
        let done = store.checklist(for: theme.id)
        VStack(alignment: .leading, spacing: 0) {
            PrimaryButton(title: busy ? "Preparing…" : "Install kit: Photos + Files folder", symbol: "bolt.fill") { installKit() }.disabled(busy).padding(.bottom, 6)
                .accessibilityIdentifier("theme.installKit")
            Text("Renders both wallpapers and all 18 icons, adds the wallpapers to Photos and writes everything to Files › Aura › \(theme.name) — one permission prompt.").font(.ui(.footnote)).foregroundStyle(.secondary).padding(.bottom, Space.m)
            if let installedFolder, let url = ThemeInstaller.filesURL(for: installedFolder) {
                Button { openURL(url) } label: { Label("Open folder in Files", systemImage: "folder") }.buttonStyle(.bordered).padding(.bottom, Space.m)
            }
            ProgressView(value: Double(done.count), total: Double(steps.count)) { Text("\(done.count) of \(steps.count) done").font(.ui(.footnote, weight: .semibold)).foregroundStyle(.secondary) }.tint(.auraAccent).padding(.bottom, Space.m)
            ForEach(steps.indices, id: \.self) { i in
                HStack(alignment: .top, spacing: 12) {
                    Button {
                        var s = done; if s.contains(i) { s.remove(i) } else { s.insert(i); Haptics.success() }
                        store.setChecklist(s, for: theme.id)
                    } label: {
                        Image(systemName: done.contains(i) ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(done.contains(i) ? Color.auraAccent : .secondary)
                            .frame(minWidth: 44, minHeight: 44, alignment: .top)
                    }
                        .accessibilityLabel(steps[i].title).accessibilityValue(done.contains(i) ? "Done" : "Not done")
                    VStack(alignment: .leading, spacing: 3) {
                        Text(steps[i].title).font(.ui(.body, weight: .semibold))
                        Text(steps[i].detail).font(.ui(.footnote)).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    if let a = steps[i].action { Button(a.title) { Haptics.tap(); a.run() }.buttonStyle(.bordered).controlSize(.small).disabled(busy) }
                }.padding(.vertical, Space.s).frame(minHeight: 44)
                if i < steps.count - 1 { Divider() }
            }
        }
        .padding(Space.l).background(Color.surface(.dark).opacity(0.55), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }

    private func installKit() {
        busy = true
        Task {
            defer { busy = false }
            do {
                let r = try await ThemeInstaller.install(theme, device: store.preferences.exportDevice)
                installedFolder = r.folder
                var done = store.checklist(for: theme.id); done.formUnion([3]); if r.savedToPhotos { done.formUnion([0, 1]) }
                store.setChecklist(done, for: theme.id)
                if r.savedToPhotos { Haptics.success(); message = "Wallpapers in Photos · \(r.iconCount) icons in Files › Aura" }
                else { Haptics.warning(); message = "Icons saved to Files. " + (r.photosError ?? "") }
            } catch { Haptics.warning(); message = error.localizedDescription }
        }
    }

    private func save(_ spec: WallpaperSpec) {
        busy = true
        Task {
            defer { busy = false }
            let img = await WallpaperExport.image(for: spec, device: store.preferences.exportDevice)
            do { try await PhotoLibrary.save(img); Haptics.success(); message = "Saved to Photos" } catch { Haptics.warning(); message = error.localizedDescription }
        }
    }
}
