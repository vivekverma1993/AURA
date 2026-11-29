import SwiftUI
import PhotosUI

struct WidgetEditorView: View {
    let initial: WidgetDesign
    var onSave: ((WidgetDesign) -> Void)?
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var d: WidgetDesign
    @State private var family: AuraFamily = .small
    @State private var tab = Tab.style
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var bgPhotoItem: PhotosPickerItem?
    @State private var message: String?
    @State private var newHabit = ""

    enum Tab: String, CaseIterable, Identifiable { case style = "Style", background = "Background", text = "Text", layout = "Layout", content = "Content", settings = "Widget Settings"
        var id: String { rawValue } }

    init(initial: WidgetDesign, onSave: ((WidgetDesign) -> Void)? = nil) { self.initial = initial; self.onSave = onSave; _d = State(initialValue: initial) }

    private var previewContext: WidgetContext {
        var c = WidgetContext(); c.habitsDone = Set(d.habits.prefix(1)); c.fitnessValue = nil; return c
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Space.l) {
                VStack(spacing: Space.m) {
                    ScrollView(.horizontal, showsIndicators: false) { HStack { ForEach(AuraFamily.allCases) { f in Chip(title: f.title, selected: family == f) { withAnimation(.snappy) { family = f } } } }.padding(.horizontal, Space.screen) }
                    ZStack {
                        RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(LinearGradient(colors: family.isLock ? [Color(hex: "#3A3A52"), Color(hex: "#1A1A26")] : [Color(hex: "#55557A"), Color(hex: "#23233A")], startPoint: .top, endPoint: .bottom))
                        FittedWidgetPreview(design: d, family: family, width: min(family.size.width * (family == .small ? 1.3 : 1), 320) , context: previewContext).padding(.vertical, 26)
                    }.padding(.horizontal, Space.screen).animation(.snappy, value: family)
                }
                ScrollView(.horizontal, showsIndicators: false) { HStack { ForEach(Tab.allCases) { t in Chip(title: t.rawValue, selected: tab == t) { withAnimation(.snappy) { tab = t } } } }.padding(.horizontal, Space.screen) }
                controls.padding(.horizontal, Space.screen)
                Spacer(minLength: 40)
            }.padding(.top, Space.s)
        }
        .background(AuraBackdrop()).navigationTitle(d.name).navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Save") { if let onSave { onSave(d) } else { store.saveWidget(d) }; store.markViewed(.widget, id: d.id); Haptics.success(); dismiss() }.fontWeight(.semibold).accessibilityIdentifier("widgetEditor.save") } }
        .toast($message)
        .onAppear { store.markViewed(.widget, id: d.id) }
        .onChange(of: bgPhotoItem) { _, item in
            guard let item else { return }
            Task {
                defer { bgPhotoItem = nil }
                guard let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) else {
                    Haptics.warning(); message = "Couldn’t load that photo"; return
                }
                guard let f = store.importImage(img) else {
                    Haptics.warning(); message = "Couldn’t save that photo"; return
                }
                d.bgPhotoFile = f; d.bgMode = .photo
            }
        }
        .onChange(of: photoItems) { _, items in
            guard !items.isEmpty else { return }
            Task {
                var files: [String] = []
                for it in items.prefix(6) {
                    if let data = try? await it.loadTransferable(type: Data.self), let img = UIImage(data: data), let f = store.importImage(img) {
                        files.append(f)
                    }
                }
                if files.isEmpty { Haptics.warning(); message = "Couldn’t import those photos" }
                else { d.photoFiles = files }
                photoItems = []
            }
        }
    }

    @ViewBuilder private var controls: some View {
        switch tab {
        case .style:
            FormCard(title: "Name & type") {
                TextField("Name", text: $d.name).textFieldStyle(.roundedBorder)
                Picker("Type", selection: $d.kind) { ForEach(WidgetKind.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) } }.pickerStyle(.menu)
                if d.kind.isInteractive { Label("Has tap-able buttons on the Home Screen", systemImage: "hand.tap").font(.ui(.footnote)).foregroundStyle(.secondary) }
            }
            FormCard(title: "Start from a style") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(PresetChoice.allCases) { p in
                            Button { p.preset.apply(to: &d); Haptics.select() } label: {
                                VStack(spacing: 4) {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LinearGradient(colors: p.preset.bg.map { Color(hex: $0) }, startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: 64, height: 64)
                                        .overlay(Circle().fill(Color(hex: p.preset.accent)).frame(width: 14, height: 14))
                                    Text(p.preset.name).font(.ui(.caption2)).lineLimit(1).frame(width: 70)
                                }
                            }.buttonStyle(ScaleButtonStyle(scale: 0.92)).foregroundStyle(.primary)
                        }
                    }
                }
            }
        case .background:
            FormCard(title: "Background") {
                Picker("Mode", selection: $d.bgMode) { ForEach(BackgroundMode.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                switch d.bgMode {
                case .solid: HexColorPicker(title: "Color", hex: colorBinding(0))
                case .gradient:
                    HexColorPicker(title: "From", hex: colorBinding(0)); HexColorPicker(title: "To", hex: colorBinding(1))
                    LabeledSlider(title: "Angle", value: $d.bgAngle, range: 0...360, step: 1, format: { "\(Int($0))°" })
                case .wallpaper:
                    NavigationLink { WallpaperEditorView(initial: d.bgWallpaper ?? WallpaperSpec(colors: d.bgColors), onSave: { d.bgWallpaper = $0 }) } label: { Label("Edit generated artwork", systemImage: "wand.and.stars") }
                    Button { var s = d.bgWallpaper ?? WallpaperSpec(colors: d.bgColors); s.seed = Int.random(in: 1...9999); d.bgWallpaper = s } label: { Label("Shuffle", systemImage: "dice") }.buttonStyle(.bordered)
                case .photo:
                    PhotosPicker(selection: $bgPhotoItem, matching: .images) { Label(d.bgPhotoFile == nil ? "Choose photo" : "Replace photo", systemImage: "photo") }.buttonStyle(.bordered)
                    if !SharedStore.isSharedAvailable { Text("Your own photos only show inside the app’s preview unless App Group sharing is active. The widget falls back to the generated artwork.").font(.ui(.footnote)).foregroundStyle(.secondary) }
                }
                LabeledSlider(title: "Opacity", value: $d.opacity, range: 0.1...1)
            }
        case .text:
            FormCard(title: "Typography") {
                Picker("Font", selection: $d.fontDesign) { ForEach(FontDesignChoice.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                Picker("Weight", selection: $d.fontWeight) { ForEach(FontWeightChoice.allCases) { Text($0.title).tag($0) } }
                LabeledSlider(title: "Size", value: $d.fontScale, range: 0.6...1.6, format: { "\(Int($0 * 100))%" })
                HexColorPicker(title: "Text color", hex: $d.textColor)
                HexColorPicker(title: "Accent color", hex: $d.accentColor)
                Picker("Alignment", selection: $d.alignment) { ForEach(AlignChoice.allCases) { Text($0.title).tag($0) } }.pickerStyle(.segmented)
                if contrastRatio(d.textColor, d.bgColors.first ?? "#000000") < 4.5, d.bgMode != .photo, d.bgMode != .wallpaper {
                    Label("Text contrast is below 4.5:1 — it may be hard to read.", systemImage: "exclamationmark.triangle.fill").font(.ui(.footnote)).foregroundStyle(.orange)
                }
            }
        case .layout:
            FormCard(title: "Layout") {
                LabeledSlider(title: "Padding", value: $d.padding, range: 0...32, step: 1, format: { "\(Int($0))" })
                LabeledSlider(title: "Corner radius (border)", value: $d.cornerRadius, range: 0...40, step: 1, format: { "\(Int($0))" })
                LabeledSlider(title: "Border", value: $d.borderWidth, range: 0...8, step: 0.5, format: { String(format: "%.1f", $0) })
                if d.borderWidth > 0 { HexColorPicker(title: "Border color", hex: $d.borderColor) }
                Picker("Decoration", selection: $d.decoration) { ForEach(DecorationChoice.allCases) { Text($0.title).tag($0) } }
                Picker("Layout", selection: $d.layoutVariant) { Text("Classic").tag(0); Text("Stacked").tag(1); Text("Alt").tag(2) }.pickerStyle(.segmented)
                Text("The outer widget shape is fixed by iOS. Corner radius shapes the inner border line.").font(.ui(.footnote)).foregroundStyle(.secondary)
            }
        case .content: content
        case .settings: cheatSheet
        }
    }

    private func colorBinding(_ i: Int) -> Binding<String> {
        Binding(get: { d.bgColors.indices.contains(i) ? d.bgColors[i] : (d.bgColors.last ?? "#000000") }, set: { v in while d.bgColors.count <= i { d.bgColors.append(v) }; d.bgColors[i] = v })
    }

    @ViewBuilder private var content: some View {
        switch d.kind {
        case .text, .quote, .note, .photo, .countdown, .fitness, .emoji:
            FormCard(title: "Content") {
                if d.kind == .emoji { TextField("Emoji", text: $d.emoji).textFieldStyle(.roundedBorder) }
                if d.kind == .note { TextEditor(text: $d.text).frame(minHeight: 90).scrollContentBackground(.hidden).padding(8).background(.black.opacity(0.15), in: RoundedRectangle(cornerRadius: 10)) }
                else { TextField(d.kind == .countdown ? "Event name" : d.kind == .fitness ? "Goal name" : "Text", text: $d.text, axis: .vertical).textFieldStyle(.roundedBorder) }
                if [.quote, .text, .note, .photo].contains(d.kind) { TextField(d.kind == .quote ? "Author" : "Subtitle", text: $d.subtext).textFieldStyle(.roundedBorder) }
                if d.kind == .countdown { DatePicker("Date", selection: $d.targetDate, displayedComponents: .date) }
                if d.kind == .fitness {
                    Stepper("Current: \(Int(d.value))", value: $d.value, in: 0...100000, step: 1)
                    Stepper("Goal: \(Int(d.goal))", value: $d.goal, in: 1...100000, step: d.goal >= 100 ? 100 : 1)
                    Text("Enter progress manually — Aura doesn’t read Health data. The + button on the widget adds to today’s count.").font(.ui(.footnote)).foregroundStyle(.secondary)
                }
            }
        case .habits:
            FormCard(title: "Habits") {
                ForEach(d.habits, id: \.self) { h in HStack { Text(h); Spacer(); Button(role: .destructive) { d.habits.removeAll { $0 == h } } label: { Image(systemName: "minus.circle.fill") }.accessibilityLabel("Remove \(h)") } }
                HStack { TextField("New habit", text: $newHabit).textFieldStyle(.roundedBorder); Button("Add") { let t = newHabit.trimmingCharacters(in: .whitespaces); if !t.isEmpty, !d.habits.contains(t) { d.habits.append(t); newHabit = "" } }.buttonStyle(.bordered) }
            }
        case .collage:
            FormCard(title: "Photos") {
                PhotosPicker(selection: $photoItems, maxSelectionCount: 6, matching: .images) { Label("Choose up to 6 photos", systemImage: "photo.on.rectangle") }.buttonStyle(.bordered)
                Text(d.photoFiles.isEmpty ? "Using generated artwork tiles." : "\(d.photoFiles.count) photos selected.").font(.ui(.footnote)).foregroundStyle(.secondary)
                if !SharedStore.isSharedAvailable { Text("Photos need App Group sharing to appear in the real widget.").font(.ui(.footnote)).foregroundStyle(.orange) }
            }
        default:
            FormCard(title: "Content") { Text("This widget has no editable content — it shows live system data (time, date, battery or progress).").font(.ui(.subheadline)).foregroundStyle(.secondary) }
        }
    }

    private var cheatSheetText: String {
        var lines = ["Widget: Aura \(d.kind.title)", "Long-press widget › Edit Widget, then set:",
                     "Background Color: \(d.bgColors.first ?? "")", "Second Background Color: \(d.bgColors.count > 1 ? d.bgColors[1] : d.bgColors.first ?? "")",
                     "Text Color: \(d.textColor)", "Accent Color: \(d.accentColor)", "Font: \(d.fontDesign.title)", "Text Size (%): \(Int(d.fontScale * 100))",
                     "Alignment: \(d.alignment.title)", "Padding: \(Int(d.padding))", "Border Width: \(Int(d.borderWidth.rounded()))", "Decoration: \(d.decoration.title)",
                     "Background Opacity (%): \(Int(d.opacity * 100))", "Layout (0–2): \(d.layoutVariant)"]
        switch d.kind {
        case .text, .quote, .note, .photo, .countdown, .fitness: lines.append("Text: \(d.text.replacingOccurrences(of: "\n", with: " / "))")
        case .emoji: lines.append("Emoji: \(d.emoji)")
        case .habits: lines.append("Habits: \(d.habits.joined(separator: ", "))")
        default: break
        }
        if [.quote, .text, .note, .photo].contains(d.kind), !d.subtext.isEmpty { lines.append("Subtitle / Author: \(d.subtext)") }
        if d.kind == .countdown { lines.append("Date: \(d.targetDate.formatted(date: .long, time: .omitted))") }
        if d.kind == .fitness { lines.append("Value: \(Int(d.value))"); lines.append("Goal: \(Int(d.goal))") }
        return lines.joined(separator: "\n")
    }

    private var cheatSheet: some View {
        FormCard(title: SharedStore.isSharedAvailable ? "Using this design in the widget" : "Matching the real widget") {
            if SharedStore.isSharedAvailable {
                Text("Save this design, then add the widget, choose Edit Widget › Saved Design and pick “\(d.name)”.").font(.ui(.subheadline))
            } else {
                Text("Without App Group sharing the widget can’t read this saved design. Use these values in the widget’s Edit Widget screen (hex colors are typed as #RRGGBB):").font(.ui(.subheadline))
                Text(cheatSheetText).font(.system(.footnote, design: .monospaced)).textSelection(.enabled).padding(10).frame(maxWidth: .infinity, alignment: .leading).background(.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 10))
                Button { UIPasteboard.general.string = cheatSheetText; Haptics.success(); message = "Copied" } label: { Label("Copy settings", systemImage: "doc.on.doc") }.buttonStyle(.bordered)
            }
        }
    }
}
