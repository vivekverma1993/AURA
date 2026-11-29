import SwiftUI
import PhotosUI

struct WallpaperEditorView: View {
    let initial: WallpaperSpec
    var onSave: ((WallpaperSpec) -> Void)?
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var spec: WallpaperSpec
    @State private var tab: Tab = .style
    @State private var previewMode = 0
    @State private var message: String?
    @State private var share: ShareItem?
    @State private var busy = false
    @State private var dragStart: CGSize?
    @State private var pinchStart: Double?
    @State private var replacePhoto: PhotosPickerItem?

    enum Tab: String, CaseIterable, Identifiable { case style = "Style", colors = "Colors", adjust = "Adjust", effects = "Effects", crop = "Crop"
        var id: String { rawValue } }

    init(initial: WallpaperSpec, onSave: ((WallpaperSpec) -> Void)? = nil) {
        self.initial = initial; self.onSave = onSave
        _spec = State(initialValue: initial)
        _tab = State(initialValue: initial.style == .photo ? .crop : .style)
    }

    private var tabs: [Tab] { spec.style == .photo ? [.crop, .adjust, .effects, .colors, .style] : [.style, .colors, .adjust, .effects] }

    var body: some View {
        ScrollView {
            VStack(spacing: Space.l) {
                preview
                Picker("Preview", selection: $previewMode) { Text("Full").tag(0); Text("Home").tag(1); Text("Lock").tag(2) }.pickerStyle(.segmented).padding(.horizontal, Space.screen)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack { ForEach(tabs) { t in Chip(title: t.rawValue, selected: tab == t) { withAnimation(.snappy) { tab = t } } } }.padding(.horizontal, Space.screen)
                }
                controls.padding(.horizontal, Space.screen)
                Spacer(minLength: 40)
            }.padding(.top, Space.s)
        }
        .background(AuraBackdrop())
        .navigationTitle(spec.name).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { exportPhotos() } label: { Label("Save to Photos", systemImage: "square.and.arrow.down") }
                    Button { exportShare() } label: { Label("Share PNG", systemImage: "square.and.arrow.up") }
                    Menu("Export size") {
                        Picker("Export size", selection: Binding(get: { store.preferences.exportDevice }, set: { v in store.updatePreferences { $0.exportDevice = v } })) {
                            ForEach(DeviceResolution.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                    }
                } label: { Image(systemName: "square.and.arrow.up") }.disabled(busy).accessibilityLabel("Export")
            }
            ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.fontWeight(.semibold).accessibilityIdentifier("wallpaperEditor.save") }
        }
        .shareSheet(item: $share)
        .toast($message)
        .onChange(of: replacePhoto) { _, item in
            guard let item else { return }
            Task {
                if let d = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: d), let f = store.importImage(img) { spec.photoFile = f; spec.style = .photo; spec.zoom = 1; spec.offsetX = 0; spec.offsetY = 0 }
                replacePhoto = nil
            }
        }
    }

    // MARK: Preview
    @ViewBuilder private var preview: some View {
        let w: CGFloat = 250
        Group {
            switch previewMode {
            case 1: PhoneMockup(screen: .home, wallpaper: spec, pack: BuiltInContent.themes[3].iconPack, widgets: Array(BuiltInContent.widgetShowcase.prefix(2)), width: w)
            case 2: PhoneMockup(screen: .lock, wallpaper: spec, pack: BuiltInContent.themes[3].iconPack, widgets: [BuiltInContent.widgetShowcase[2], BuiltInContent.widgetShowcase[5]], width: w)
            default:
                WallpaperImageView(spec: spec, pixelWidth: 560).aspectRatio(0.4615, contentMode: .fit).frame(width: w)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(.white.opacity(0.15)))
                    .shadow(color: .black.opacity(0.35), radius: 16, y: 8)
                    .gesture(spec.style == .photo ? cropGesture(width: w) : nil)
            }
        }
    }

    private func cropGesture(width: CGFloat) -> some Gesture {
        SimultaneousGesture(
            DragGesture().onChanged { v in
                if dragStart == nil { dragStart = CGSize(width: spec.offsetX, height: spec.offsetY) }
                let k = 2.0 / Double(max(1, spec.zoom))
                spec.offsetX = clamp((dragStart?.width ?? 0) - Double(v.translation.width / width) * k, -1, 1)
                spec.offsetY = clamp((dragStart?.height ?? 0) - Double(v.translation.height / (width * 2.1667)) * k, -1, 1)
            }.onEnded { _ in dragStart = nil },
            MagnifyGesture().onChanged { v in
                if pinchStart == nil { pinchStart = spec.zoom }
                spec.zoom = clamp((pinchStart ?? 1) * Double(v.magnification), 1, 4)
            }.onEnded { _ in pinchStart = nil })
    }

    private func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double { min(hi, max(lo, v)) }

    // MARK: Controls
    @ViewBuilder private var controls: some View {
        switch tab {
        case .style:
            FormCard(title: "Name") { TextField("Name", text: $spec.name).font(.ui(.body)).textFieldStyle(.roundedBorder) }
            FormCard(title: "Pattern") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                    ForEach(WallpaperStyle.allCases.filter { $0 != .photo }) { s in
                        Chip(title: s.title, selected: spec.style == s) { spec.style = s; spec.category = ThemeGenerator.category(for: s) }
                    }
                }
                LabeledSlider(title: "Detail", value: $spec.complexity, range: 0...1)
                LabeledSlider(title: "Angle", value: $spec.angle, range: 0...360, step: 1, format: { "\(Int($0))°" })
                Button { spec.seed = Int.random(in: 1...99999); Haptics.tap() } label: { Label("Shuffle composition", systemImage: "dice") }.buttonStyle(.bordered)
                Picker("Category", selection: $spec.category) { ForEach(WallpaperCategory.allCases) { Text($0.title).tag($0) } }
            }
        case .colors:
            FormCard(title: "Palette") {
                ForEach(spec.colors.indices, id: \.self) { i in
                    HStack {
                        HexColorPicker(title: "Color \(i + 1)", hex: $spec.colors[i])
                        if spec.colors.count > 2 { Button(role: .destructive) { spec.colors.remove(at: i) } label: { Image(systemName: "minus.circle.fill") }.accessibilityLabel("Remove color \(i + 1)") }
                    }
                }
                HStack {
                    Button { if spec.colors.count < 8 { spec.colors.append(spec.colors.last ?? "#FFFFFF") } } label: { Label("Add color", systemImage: "plus.circle") }.buttonStyle(.bordered)
                    Button { spec.colors = ThemeGenerator.randomPalette(seed: Int.random(in: 1...99999)); Haptics.tap() } label: { Label("Random palette", systemImage: "dice") }.buttonStyle(.bordered)
                }
                PaletteStrip(colors: spec.colors, height: 14)
            }
        case .adjust:
            FormCard(title: "Tone") {
                LabeledSlider(title: "Brightness", value: $spec.brightness, range: -0.5...0.5)
                LabeledSlider(title: "Contrast", value: $spec.contrast, range: 0.5...1.6)
                LabeledSlider(title: "Saturation", value: $spec.saturation, range: 0...2)
                LabeledSlider(title: "Blur", value: $spec.blur, range: 0...40, step: 0.5, format: { String(format: "%.1f", $0) })
                Button("Reset adjustments") { spec.brightness = 0; spec.contrast = 1; spec.saturation = 1; spec.blur = 0 }.buttonStyle(.bordered)
            }
        case .effects:
            FormCard(title: "Texture") { LabeledSlider(title: "Grain", value: $spec.noise, range: 0...1) }
            FormCard(title: "Gradient overlay") {
                Toggle("Overlay", isOn: $spec.overlay.enabled)
                if spec.overlay.enabled {
                    HexColorPicker(title: "Color", hex: $spec.overlay.colorHex)
                    LabeledSlider(title: "Strength", value: $spec.overlay.opacity, range: 0...1)
                    Picker("Direction", selection: $spec.overlay.direction) { ForEach(OverlaySpec.Direction.allCases, id: \.self) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                }
            }
        case .crop:
            FormCard(title: "Crop & resize") {
                Text("Drag the preview to reposition, pinch to zoom. The crop matches your iPhone screen.").font(.ui(.footnote)).foregroundStyle(.secondary)
                LabeledSlider(title: "Zoom", value: $spec.zoom, range: 1...4, format: { String(format: "%.1f×", $0) })
                LabeledSlider(title: "Horizontal", value: $spec.offsetX, range: -1...1)
                LabeledSlider(title: "Vertical", value: $spec.offsetY, range: -1...1)
                HStack {
                    Button("Reset crop") { spec.zoom = 1; spec.offsetX = 0; spec.offsetY = 0 }.buttonStyle(.bordered)
                    PhotosPicker(selection: $replacePhoto, matching: .images) { Label("Replace photo", systemImage: "photo") }.buttonStyle(.bordered)
                }
            }
            FormCard(title: "Name") { TextField("Name", text: $spec.name).textFieldStyle(.roundedBorder) }
        }
    }

    // MARK: Actions
    private func save() {
        if let onSave { onSave(spec) } else { store.saveWallpaper(spec) }
        Haptics.success(); dismiss()
    }
    private func exportPhotos() {
        busy = true
        Task {
            defer { busy = false }
            let img = await WallpaperExport.image(for: spec, device: store.preferences.exportDevice)
            do { try await PhotoLibrary.save(img); Haptics.success(); message = "Saved \(Int(img.size.width))×\(Int(img.size.height)) to Photos" } catch { Haptics.warning(); message = error.localizedDescription }
        }
    }
    private func exportShare() {
        Task {
            let img = await WallpaperExport.image(for: spec, device: store.preferences.exportDevice)
            if let url = ExportFiles.writePNG(img, name: spec.name) { share = ShareItem(url: url) }
        }
    }
}
