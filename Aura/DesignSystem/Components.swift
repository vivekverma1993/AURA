import SwiftUI
import UIKit

struct SectionHeader: View {
    let title: String
    var subtitle: String?
    var actionTitle: String?
    var action: (() -> Void)?
    var body: some View {
        HStack(alignment: .lastTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.display(.title2)).accessibilityAddTraits(.isHeader)
                if let subtitle { Text(subtitle).font(.ui(.subheadline)).foregroundStyle(.secondary) }
            }
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle) { Haptics.select(); action() }.font(.ui(.subheadline, weight: .semibold))
            }
        }
        .padding(.horizontal, Space.screen)
    }
}

struct Chip: View {
    let title: String
    var symbol: String?
    var selected: Bool
    var action: () -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Button { Haptics.select(); action() } label: {
            HStack(spacing: 6) {
                if let symbol { Image(systemName: symbol).imageScale(.small) }
                Text(title).font(.ui(.subheadline, weight: .semibold))
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(minHeight: 44)
            .foregroundStyle(selected ? Color.black : Color.primary)
            .background(selected ? Color.white : Color.surface(scheme), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.primary.opacity(selected ? 0 : 0.08)))
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
    }
}

struct PrimaryButton: View {
    let title: String
    var symbol: String?
    var prominent = true
    var action: () -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Button { Haptics.tap(); action() } label: {
            HStack(spacing: 8) {
                if let symbol { Image(systemName: symbol) }
                Text(title).font(.ui(.headline))
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(prominent ? Color.black : Color.primary)
            .background(prominent ? AnyShapeStyle(Color.white) : AnyShapeStyle(Color.surface(scheme)), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.primary.opacity(prominent ? 0 : 0.1)))
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct EmptyStateView: View {
    let symbol: String, title: String, message: String
    var actionTitle: String?
    var action: (() -> Void)?
    var body: some View {
        VStack(spacing: Space.m) {
            Image(systemName: symbol).font(.system(size: 40, weight: .light)).foregroundStyle(.secondary)
                .padding(22).background(.ultraThinMaterial, in: Circle())
            Text(title).font(.display(.title3))
            Text(message).font(.ui(.subheadline)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if let actionTitle, let action { Button(actionTitle, action: action).buttonStyle(.borderedProminent).tint(.auraAccent).padding(.top, 4) }
        }
        .padding(Space.xl).frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Async-rendered wallpaper with synchronous cache hits.
struct WallpaperImageView: View {
    let spec: WallpaperSpec
    var pixelWidth: CGFloat = 300
    @State private var image: UIImage?
    private var size: CGSize { CGSize(width: pixelWidth, height: (pixelWidth * 2.1667).rounded()) }
    var body: some View {
        ZStack {
            Color(hex: spec.color(0))
            if let image { Image(uiImage: image).resizable().scaledToFill().transition(.opacity) }
        }
        .task(id: spec) {
            let s = spec, sz = size
            if let hit = WallpaperRenderer.peek(s, pixelSize: sz) { image = hit; return }
            let img = await Task.detached(priority: .userInitiated) { WallpaperRenderer.cached(s, pixelSize: sz) }.value
            withAnimation(.easeOut(duration: 0.2)) { image = img }
        }
        .accessibilityHidden(true)
    }
}

struct WallpaperCard: View {
    let spec: WallpaperSpec
    var isFavorite = false
    var width: CGFloat? = nil
    var showTitle = true
    var body: some View {
        WallpaperImageView(spec: spec, pixelWidth: 300)
            .aspectRatio(0.4615, contentMode: .fit)
            .frame(width: width)
            .clipShape(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                if showTitle {
                    Text(spec.name).font(.ui(.caption, weight: .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.black.opacity(0.55), in: Capsule()).padding(8)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isFavorite { Image(systemName: "heart.fill").font(.caption).foregroundStyle(.pink).padding(7).background(.ultraThinMaterial, in: Circle()).padding(8) }
            }
            .overlay(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).strokeBorder(.white.opacity(0.1), lineWidth: 0.75))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(spec.name), \(spec.category.title) wallpaper\(isFavorite ? ", favorite" : "")")
    }
}

struct LabeledSlider: View {
    let title: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 0.01
    var format: (Double) -> String = { String(format: "%.2f", $0) }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack { Text(title).font(.ui(.subheadline)); Spacer(); Text(format(value)).font(.ui(.footnote)).monospacedDigit().foregroundStyle(.secondary) }
            Slider(value: $value, in: range, step: step).tint(.auraAccent)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(format(value))
    }
}

struct HexColorPicker: View {
    let title: String
    @Binding var hex: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ColorPicker(title, selection: Binding(get: { Color(hex: hex) }, set: { hex = UIColor($0).hexString }), supportsOpacity: false)
                .font(.ui(.subheadline))
            if !UIColor.isValidHex(hex) {
                Text("Invalid color — using black until fixed.").font(.ui(.caption2)).foregroundStyle(.orange)
            }
        }
    }
}

struct PaletteStrip: View {
    let colors: [String]
    var height: CGFloat = 10
    var body: some View {
        HStack(spacing: 0) { ForEach(colors.indices, id: \.self) { Color(hex: colors[$0]) } }
            .frame(height: height).clipShape(Capsule())
            .accessibilityLabel("Color palette, \(colors.count) colors")
    }
}

struct FormCard<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if let title { Text(title).font(.ui(.footnote, weight: .semibold)).foregroundStyle(.secondary).textCase(.uppercase) }
            content
        }
        .padding(Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface(scheme), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

struct ShareableImage: Transferable {
    let image: UIImage, name: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.image.pngData() ?? Data() }
    }
}

/// Toast-like banner for transient feedback.
struct Toast: ViewModifier {
    @Binding var message: String?
    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let message {
                Text(message).font(.ui(.subheadline, weight: .semibold)).padding(.horizontal, 16).padding(.vertical, 10)
                    .glass(radius: 22).padding(.top, 8).transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: message) { try? await Task.sleep(for: .seconds(2.4)); withAnimation { self.message = nil } }
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: message)
    }
}
extension View { func toast(_ message: Binding<String?>) -> some View { modifier(Toast(message: message)) } }
