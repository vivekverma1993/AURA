import SwiftUI
import PhotosUI

struct IconPackEditorView: View {
    let initial: IconPackSpec
    var onSave: ((IconPackSpec) -> Void)?
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var pack: IconPackSpec
    @State private var selected: AppIconInfo?
    @State private var share: ShareItem?
    @State private var message: String?
    @State private var guide: GuidesView.Topic?
    @State private var showWebClips = false

    init(initial: IconPackSpec, onSave: ((IconPackSpec) -> Void)? = nil) { self.initial = initial; self.onSave = onSave; _pack = State(initialValue: initial) }

    var body: some View {
        ScrollView {
            VStack(spacing: Space.l) {
                FormCard(title: "Preview — tap an icon to export or override it") {
                    AppIconGrid(pack: pack, columns: 6, iconSize: 50, showNames: true) { selected = $0 }
                }
                FormCard(title: "Name") { TextField("Name", text: $pack.name).textFieldStyle(.roundedBorder) }
                FormCard(title: "Shape & fill") {
                    ScrollView(.horizontal, showsIndicators: false) { HStack { ForEach(IconShape.allCases) { s in Chip(title: s.title, selected: pack.style.shape == s) { pack.style.shape = s } } } }
                    ScrollView(.horizontal, showsIndicators: false) { HStack { ForEach(IconFill.allCases) { f in Chip(title: f.title, selected: pack.style.fill == f) { pack.style.fill = f } } } }
                    Toggle("Minimalist (thin symbol, outline)", isOn: $pack.style.minimal)
                    Toggle("Use each app’s own tint", isOn: $pack.style.useBrandTints)
                }
                FormCard(title: "Colors") {
                    HexColorPicker(title: "Background", hex: Binding(get: { pack.style.colors.first ?? "#444444" }, set: { if pack.style.colors.isEmpty { pack.style.colors = [$0, $0] } else { pack.style.colors[0] = $0 } }))
                    HexColorPicker(title: "Gradient end", hex: Binding(get: { pack.style.colors.count > 1 ? pack.style.colors[1] : "#222222" }, set: { while pack.style.colors.count < 2 { pack.style.colors.append($0) }; pack.style.colors[1] = $0 }))
                    HexColorPicker(title: "Symbol", hex: $pack.style.foreground)
                    if contrastRatio(pack.style.foreground, pack.style.colors.first ?? "#000000") < 3 { Label("Low contrast between symbol and background", systemImage: "exclamationmark.triangle.fill").font(.ui(.footnote)).foregroundStyle(.orange) }
                }
                FormCard(title: "Details") {
                    LabeledSlider(title: "Symbol size", value: $pack.style.symbolScale, range: 0.3...0.7)
                    Picker("Weight", selection: $pack.style.symbolWeight) { ForEach(FontWeightChoice.allCases) { Text($0.title).tag($0) } }
                    LabeledSlider(title: "Border", value: $pack.style.borderWidth, range: 0...10, step: 0.5, format: { String(format: "%.1f", $0) })
                    if pack.style.borderWidth > 0 { HexColorPicker(title: "Border color", hex: $pack.style.borderColor) }
                    LabeledSlider(title: "Shadow", value: $pack.style.shadow, range: 0...1)
                }
                FormCard(title: "Export") {
                    PrimaryButton(title: "Export all 18 icons (.zip)", symbol: "square.and.arrow.up") { if let u = ExportFiles.iconPackZip(pack: pack) { share = ShareItem(url: u) } else { message = "Export failed" } }
                    PrimaryButton(title: "Install icons on Home Screen", symbol: "square.and.arrow.down.on.square") { showWebClips = true }
                    PrimaryButton(title: "How to install with Shortcuts", symbol: "questionmark.circle", prominent: false) { guide = .icons }
                    Text("Icons are exported at 1024 px, full-bleed, so iOS can apply its own corner mask.").font(.ui(.footnote)).foregroundStyle(.secondary)
                }
            }.padding(Space.screen)
        }
        .background(AuraBackdrop()).navigationTitle("Icon Pack").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Save") { if let onSave { onSave(pack) } else { store.saveIconPack(pack) }; store.markViewed(.iconPack, id: pack.id); Haptics.success(); dismiss() }.fontWeight(.semibold) } }
        .onAppear { store.markViewed(.iconPack, id: pack.id) }
        .sheet(item: $selected) { app in IconDetailSheet(app: app, pack: $pack) }
        .sheet(item: $guide) { GuidesView(topic: $0) }
        .sheet(isPresented: $showWebClips) { WebClipInstallSheet(pack: pack) }
        .shareSheet(item: $share).toast($message)
    }
}

struct IconDetailSheet: View {
    let app: AppIconInfo
    @Binding var pack: IconPackSpec
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var message: String?
    @State private var share: ShareItem?
    @State private var photoItem: PhotosPickerItem?

    private var override: IconOverride { pack.overrides[app.id] ?? IconOverride() }
    private func edit(_ f: (inout IconOverride) -> Void) { var o = override; f(&o); pack.overrides[app.id] = o }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.l) {
                    Image(uiImage: IconRenderer.render(app: app, pack: pack, size: 480)).resizable().frame(width: 160, height: 160).shadow(radius: 14, y: 8)
                    Text(app.name).font(.display(.title2))
                    FormCard(title: "Override just this icon") {
                        TextField("SF Symbol name", text: Binding(get: { override.symbol ?? app.symbol }, set: { v in edit { $0.symbol = v.isEmpty ? nil : v } })).textFieldStyle(.roundedBorder).autocorrectionDisabled().textInputAutocapitalization(.never)
                        if UIImage(systemName: override.symbol ?? app.symbol) == nil { Label("Unknown symbol — a fallback is used", systemImage: "exclamationmark.triangle").font(.ui(.footnote)).foregroundStyle(.orange) }
                        HexColorPicker(title: "Background", hex: Binding(get: { override.backgroundHex ?? pack.style.colors.first ?? "#444444" }, set: { v in edit { $0.backgroundHex = v } }))
                        HexColorPicker(title: "Symbol", hex: Binding(get: { override.foregroundHex ?? pack.style.foreground }, set: { v in edit { $0.foregroundHex = v } }))
                        PhotosPicker(selection: $photoItem, matching: .images) { Label("Use my own image", systemImage: "photo.badge.plus") }.buttonStyle(.bordered)
                        Button("Reset to pack style", role: .destructive) { pack.overrides[app.id] = nil }.buttonStyle(.bordered)
                    }
                    HStack {
                        PrimaryButton(title: "Save to Photos", symbol: "square.and.arrow.down") {
                            Task { do { try await PhotoLibrary.save(IconRenderer.render(app: app, pack: pack, size: 1024, bleed: true)); Haptics.success(); message = "Saved" } catch { message = error.localizedDescription } }
                        }
                        PrimaryButton(title: "Share", symbol: "square.and.arrow.up", prominent: false) {
                            if let u = ExportFiles.writePNG(IconRenderer.render(app: app, pack: pack, size: 1024, bleed: true), name: app.name) { share = ShareItem(url: u) }
                        }
                    }
                }.padding(Space.screen)
            }
            .background(AuraBackdrop()).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .shareSheet(item: $share).toast($message)
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task { if let d = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: d), let f = store.importImage(img) { edit { $0.imageFile = f } }; photoItem = nil }
            }
        }
        .presentationDetents([.large])
    }
}
