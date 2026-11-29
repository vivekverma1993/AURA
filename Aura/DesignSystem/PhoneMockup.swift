import SwiftUI

/// A widget rendered exactly as the system would: clipped background + the shared canvas.
struct WidgetPreview: View {
    let design: WidgetDesign
    var family: AuraFamily = .small
    var context = WidgetContext()
    var body: some View {
        let size = family.size
        Group {
            if family.isLock {
                ZStack {
                    RoundedRectangle(cornerRadius: family == .lockCircular ? size.width / 2 : 16, style: .continuous).fill(.white.opacity(0.18))
                    WidgetCanvas(design: design, family: family, context: context).padding(family == .lockCircular ? 6 : 8).foregroundStyle(.white)
                }
            } else {
                WidgetCanvas(design: design, family: family, context: context)
                    .background { WidgetBackgroundView(design: design) }
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
        }
        .frame(width: size.width, height: size.height)
    }
}

/// Scales a widget preview to a given width.
struct FittedWidgetPreview: View {
    let design: WidgetDesign
    var family: AuraFamily = .small
    var width: CGFloat
    var context = WidgetContext()
    var body: some View {
        let k = width / family.size.width
        WidgetPreview(design: design, family: family, context: context)
            .scaleEffect(k, anchor: .topLeading)
            .frame(width: width, height: family.size.height * k, alignment: .topLeading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(design.kind.title) widget preview")
    }
}

/// Realistic iPhone home / lock screen mock-up built from a theme's parts.
struct PhoneMockup: View {
    enum Screen { case home, lock }
    var screen: Screen = .home
    let wallpaper: WallpaperSpec
    let pack: IconPackSpec
    let widgets: [WidgetDesign]
    var textColor: Color = .white
    var fontDesign: Font.Design = .rounded
    var width: CGFloat = 200
    var time = Date(timeIntervalSince1970: 1_760_000_000)

    private let base = CGSize(width: 390, height: 844)
    private var k: CGFloat { width / base.width }

    private var screenContent: some View {
        ZStack {
            WallpaperImageView(spec: wallpaper, pixelWidth: width > 260 ? 600 : 300).frame(width: base.width, height: base.height)
            if screen == .home { home } else { lock }
            Capsule().fill(.black).frame(width: 118, height: 34).position(x: base.width / 2, y: 30)
        }
        .frame(width: base.width, height: base.height)
    }

    private var bezelShape: RoundedRectangle { RoundedRectangle(cornerRadius: 52, style: .continuous) }

    var body: some View {
        let framed = screenContent
            .clipShape(bezelShape)
            .overlay(bezelShape.strokeBorder(Color.black, lineWidth: 8))
            .overlay(bezelShape.strokeBorder(Color.white.opacity(0.22), lineWidth: 1.5).padding(-1))
        return framed
            .scaleEffect(k, anchor: .topLeading)
            .frame(width: base.width * k, height: base.height * k, alignment: .topLeading)
            .shadow(color: .black.opacity(0.35), radius: 18 * max(k, 0.4), y: 10)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(screen == .home ? "Home screen preview" : "Lock screen preview")
    }

    private func icon(_ id: String) -> some View {
        let app = AppCatalog.app(id) ?? AppCatalog.apps[0]
        return VStack(spacing: 5) {
            Image(uiImage: IconRenderer.cached(app: app, pack: pack, size: 140)).resizable().frame(width: 60, height: 60)
            Text(app.name).font(.system(size: 10.5, weight: .medium)).foregroundStyle(.white).shadow(color: .black.opacity(0.4), radius: 2).lineLimit(1)
        }.frame(width: 70)
    }

    private var home: some View {
        let apps = ["messages", "safari", "camera", "photos", "maps", "calendar", "notes", "music", "settings", "clock", "youtube", "gmail", "whatsapp", "instagram", "fitness", "calculator"]
        let medium = widgets.first(where: { $0.kind == .digitalClock || $0.kind == .quote || $0.kind == .calendar }) ?? widgets.first
        let small = widgets.dropFirst().first
        return ZStack(alignment: .top) {
            HStack {
                Text("9:41").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                Spacer()
                HStack(spacing: 5) { Image(systemName: "cellularbars"); Image(systemName: "wifi"); Image(systemName: "battery.100") }.font(.system(size: 13)).foregroundStyle(.white)
            }.padding(.horizontal, 32).padding(.top, 20).frame(height: 56)
            VStack(spacing: 14) {
                if let medium { WidgetPreview(design: medium, family: .medium) }
                HStack(alignment: .top, spacing: 14) {
                    if let small { WidgetPreview(design: small, family: .small) }
                    LazyVGrid(columns: [GridItem(.fixed(70)), GridItem(.fixed(70))], spacing: 4) {
                        ForEach(apps.prefix(4), id: \.self) { icon($0) }
                    }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                    ForEach(apps.dropFirst(4).prefix(8), id: \.self) { icon($0) }
                }
            }
            .padding(.horizontal, 26).padding(.top, 70)
            VStack { Spacer()
                HStack(spacing: 22) { ForEach(["phone", "safari", "messages", "music"], id: \.self) { id in
                    let app = AppCatalog.app(id) ?? AppCatalog.apps[0]
                    Image(uiImage: IconRenderer.cached(app: app, pack: pack, size: 140)).resizable().frame(width: 60, height: 60) } }
                    .padding(.horizontal, 18).padding(.vertical, 14)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
                    .padding(.bottom, 22)
            }
        }
    }

    private var lock: some View {
        let lockWidgets = widgets.filter { $0.kind != .photo && $0.kind != .collage }
        return ZStack {
            VStack(spacing: 0) {
                Text(time, format: .dateTime.weekday(.wide).month(.wide).day()).font(.system(size: 19, weight: .semibold, design: fontDesign)).foregroundStyle(textColor.opacity(0.9)).padding(.top, 92)
                Text("9:41").font(.system(size: 104, weight: .bold, design: fontDesign)).foregroundStyle(textColor).shadow(color: .black.opacity(0.15), radius: 8)
                HStack(spacing: 8) {
                    if let w = lockWidgets.first { WidgetPreview(design: w, family: .lockRectangular) }
                    if lockWidgets.count > 1 { WidgetPreview(design: lockWidgets[1], family: .lockCircular) }
                    if lockWidgets.count > 2 { WidgetPreview(design: lockWidgets[2], family: .lockCircular) }
                }.padding(.top, 10)
                Spacer()
            }
            VStack { Spacer()
                HStack {
                    Image(systemName: "flashlight.off.fill").font(.system(size: 22)).frame(width: 56, height: 56).background(.ultraThinMaterial, in: Circle())
                    Spacer()
                    Image(systemName: "camera.fill").font(.system(size: 22)).frame(width: 56, height: 56).background(.ultraThinMaterial, in: Circle())
                }.foregroundStyle(.white).padding(.horizontal, 44)
                Capsule().fill(.white.opacity(0.9)).frame(width: 140, height: 5).padding(.top, 26).padding(.bottom, 10)
            }
        }
    }
}

struct AppIconGrid: View {
    let pack: IconPackSpec
    var columns = 6
    var iconSize: CGFloat = 56
    var showNames = false
    var onTap: ((AppIconInfo) -> Void)?
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 12) {
            ForEach(AppCatalog.apps) { app in
                Button { Haptics.tap(); onTap?(app) } label: {
                    VStack(spacing: 4) {
                        Image(uiImage: IconRenderer.cached(app: app, pack: pack, size: iconSize * 3)).resizable().frame(width: iconSize, height: iconSize)
                        if showNames { Text(app.name).font(.ui(.caption2)).foregroundStyle(.secondary).lineLimit(1) }
                    }
                }
                .buttonStyle(ScaleButtonStyle(scale: 0.9))
                .accessibilityLabel("\(app.name) icon")
            }
        }
    }
}
