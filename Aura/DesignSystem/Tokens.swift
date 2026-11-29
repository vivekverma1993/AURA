import SwiftUI

enum Space {
    static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16, xl: CGFloat = 24, xxl: CGFloat = 36
    static let screen: CGFloat = 20
}

enum Radius {
    static let card: CGFloat = 24, tile: CGFloat = 18, chip: CGFloat = 14
}

extension Font {
    /// Editorial display face for hero titles.
    static func display(_ style: Font.TextStyle = .largeTitle, weight: Font.Weight = .bold) -> Font { .system(style, design: .serif, weight: weight) }
    static func ui(_ style: Font.TextStyle = .body, weight: Font.Weight = .regular) -> Font { .system(style, design: .rounded, weight: weight) }
}

extension Color {
    static let auraAccent = Color(red: 0.486, green: 0.514, blue: 1.0)
    static func surface(_ scheme: ColorScheme) -> Color { scheme == .dark ? Color.white.opacity(0.07) : Color.black.opacity(0.045) }
}

/// Soft atmospheric backdrop used behind every tab.
struct AuraBackdrop: View {
    @Environment(\.colorScheme) private var scheme
    var tint: Color = .auraAccent
    var body: some View {
        ZStack {
            (scheme == .dark ? Color(red: 0.04, green: 0.04, blue: 0.06) : Color(red: 0.96, green: 0.96, blue: 0.975))
            RadialGradient(colors: [tint.opacity(scheme == .dark ? 0.22 : 0.14), .clear], center: .topLeading, startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Color.pink.opacity(scheme == .dark ? 0.10 : 0.07), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 380)
        }
        .ignoresSafeArea()
    }
}

struct ScaleButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct GlassBackground: ViewModifier {
    var radius: CGFloat = Radius.card
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 0.75))
    }
}
extension View {
    func glass(radius: CGFloat = Radius.card) -> some View { modifier(GlassBackground(radius: radius)) }
}
