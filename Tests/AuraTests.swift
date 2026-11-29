import XCTest
import UIKit
@testable import Aura

final class RendererTests: XCTestCase {
    func testRenderIsDeterministicAndSized() {
        let spec = BuiltInContent.wallpapers[10]
        let a = WallpaperRenderer.render(spec, pixelSize: CGSize(width: 195, height: 422))
        let b = WallpaperRenderer.render(spec, pixelSize: CGSize(width: 195, height: 422))
        XCTAssertEqual(a.size, CGSize(width: 195, height: 422))
        XCTAssertEqual(a.pngData(), b.pngData())
    }

    func testEveryBuiltInWallpaperRenders() {
        for spec in BuiltInContent.wallpapers {
            let img = WallpaperRenderer.render(spec, pixelSize: CGSize(width: 90, height: 195))
            XCTAssertEqual(img.cgImage?.width, 90, spec.name)
        }
    }

    func testPostProcessingChangesOutput() {
        var spec = BuiltInContent.wallpapers[0]
        let base = WallpaperRenderer.render(spec, pixelSize: CGSize(width: 100, height: 216)).pngData()
        spec.blur = 10; spec.brightness = 0.2; spec.noise = 0.5; spec.overlay.enabled = true
        XCTAssertNotEqual(base, WallpaperRenderer.render(spec, pixelSize: CGSize(width: 100, height: 216)).pngData())
    }

    func testExportResolutions() {
        let spec = BuiltInContent.wallpapers[0]
        let size = DeviceResolution.iPhone15Pro.pixels
        let img = WallpaperRenderer.render(spec, pixelSize: size)
        XCTAssertEqual(img.cgImage?.width, 1179); XCTAssertEqual(img.cgImage?.height, 2556)
    }

    func testPhotoStyleUsesLoader() {
        WallpaperRenderer.photoLoader = { _ in
            UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 40, height: 40)) }
        }
        defer { WallpaperRenderer.photoLoader = { SharedStore.loadImage(named: $0) } }
        var s = WallpaperSpec(style: .photo); s.photoFile = "x.jpg"
        let img = WallpaperRenderer.render(s, pixelSize: CGSize(width: 60, height: 130))
        let px = img.cgImage!.dataProvider!.data as Data?
        XCTAssertNotNil(px)
        XCTAssertGreaterThan(UIColor(cgColor: img.cgImage!.cropping(to: CGRect(x: 30, y: 60, width: 1, height: 1))!.averageColor).hsb.s, 0.5)
    }
}

private extension CGImage {
    var averageColor: CGColor {
        var px = [UInt8](repeating: 0, count: 4)
        let c = CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(self, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return UIColor(red: CGFloat(px[0]) / 255, green: CGFloat(px[1]) / 255, blue: CGFloat(px[2]) / 255, alpha: 1).cgColor
    }
}

final class ContentTests: XCTestCase {
    func testStarterThemesAndCategories() {
        XCTAssertGreaterThanOrEqual(BuiltInContent.themes.count, 12)
        XCTAssertEqual(Set(BuiltInContent.themes.map(\.id)).count, BuiltInContent.themes.count)
        for c in WallpaperCategory.allCases { XCTAssertGreaterThanOrEqual(BuiltInContent.wallpapers.filter { $0.category == c }.count, 3, c.title) }
        for name in ["Midnight Black", "Black & Gold", "Neon Cyberpunk", "Apple Minimal", "Deep Space", "Ocean Blue", "Japanese Zen", "Retro Synthwave", "Glass UI", "Pastel Dream", "Emerald Luxury", "Monochrome"] {
            XCTAssertTrue(BuiltInContent.themes.contains { $0.name == name }, name)
        }
    }

    func testAppCatalogSymbolsExist() {
        XCTAssertEqual(AppCatalog.apps.count, 18)
        for a in AppCatalog.apps { XCTAssertNotNil(UIImage(systemName: a.symbol), "\(a.name): \(a.symbol)") }
    }

    func testIconRender() {
        let pack = BuiltInContent.themes[1].iconPack
        for fill in IconFill.allCases { for shape in IconShape.allCases {
            var p = pack; p.style.fill = fill; p.style.shape = shape
            let img = IconRenderer.render(app: AppCatalog.apps[0], pack: p, size: 128, bleed: true)
            XCTAssertEqual(img.size, CGSize(width: 128, height: 128))
        } }
    }

    func testPresetsCoverEveryChoice() { for p in PresetChoice.allCases { XCTAssertNotNil(StylePreset.all[p]) } }
    func testHexRoundTrip() { XCTAssertEqual(UIColor(hex: "#1A2B3C").hexString, "#1A2B3C"); XCTAssertEqual(UIColor(hex: "fff").hexString, "#FFFFFF") }
    func testInvalidHexFallsBackAndValidates() {
        XCTAssertFalse(UIColor.isValidHex("not-a-color"))
        XCTAssertTrue(UIColor.isValidHex("#ABC"))
        XCTAssertEqual(UIColor(hex: "garbage").hexString, "#000000")
    }
    func testContrastRatio() { XCTAssertEqual(contrastRatio("#000000", "#FFFFFF"), 21, accuracy: 0.01) }
    func testThemePaletteSafeAccess() {
        var t = ThemeDefinition(); t.palette = ["#111111"]
        XCTAssertEqual(t.swatch(4), "#111111")
        XCTAssertEqual(t.normalized().palette.count, 5)
    }
}

final class GeneratorTests: XCTestCase {
    func testPaletteExtraction() {
        let img = UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64)).image { c in
            UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 64, height: 40))
            UIColor.blue.setFill(); c.fill(CGRect(x: 0, y: 40, width: 64, height: 24))
        }
        let p = PaletteExtractor.extract(from: img, count: 2)
        XCTAssertEqual(p.count, 2)
        XCTAssertEqual(UIColor(hex: p[0]).hsb.h, 0, accuracy: 0.05)      // dominant red first
        XCTAssertEqual(UIColor(hex: p[1]).hsb.h, 2.0 / 3, accuracy: 0.05)
    }

    func testThemeGenerationIsCoordinatedAndReadable() {
        for seed in 1...40 {
            let t = ThemeGenerator.randomTheme(seed: seed)
            XCTAssertEqual(t.palette.count, 5)
            XCTAssertGreaterThanOrEqual(t.widgets.count, 3)
            for w in t.widgets where w.bgMode == .gradient { XCTAssertGreaterThanOrEqual(contrastRatio(w.textColor, w.bgColors[0]), 4.5, "seed \(seed)") }
        }
        XCTAssertEqual(ThemeGenerator.randomPalette(seed: 5), ThemeGenerator.randomPalette(seed: 5))
        XCTAssertNotEqual(ThemeGenerator.randomPalette(seed: 5), ThemeGenerator.randomPalette(seed: 6))
    }

    func testDuplicateIsIndependent() {
        let t = BuiltInContent.themes[0]; let d = t.duplicated()
        XCTAssertNotEqual(t.id, d.id); XCTAssertFalse(d.isBuiltIn); XCTAssertNotEqual(t.homeWallpaper.id, d.homeWallpaper.id)
    }
}

final class PackageTests: XCTestCase {
    func testRoundTripWithPhotoAsset() throws {
        let img = UIGraphicsImageRenderer(size: CGSize(width: 30, height: 30)).image { c in UIColor.green.setFill(); c.fill(CGRect(x: 0, y: 0, width: 30, height: 30)) }
        let file = try XCTUnwrap(SharedStore.saveImage(img))
        var t = ThemeGenerator.randomTheme(seed: 3)
        t.homeWallpaper.style = .photo; t.homeWallpaper.photoFile = file
        let data = try ThemePackage.export(t)
        SharedStore.deleteImage(named: file)
        let imported = try ThemePackage.import(data)
        XCTAssertNotEqual(imported.id, t.id)
        XCTAssertEqual(imported.name, t.name)
        let newFile = try XCTUnwrap(imported.homeWallpaper.photoFile)
        XCTAssertNotEqual(newFile, file)
        XCTAssertNotNil(SharedStore.loadImage(named: newFile))
        SharedStore.deleteImage(named: newFile)
    }

    func testRejectsGarbageAndFutureVersions() throws {
        XCTAssertThrowsError(try ThemePackage.import(Data("{}".utf8)))
        var pkg = ThemePackage(theme: BuiltInContent.themes[0]); pkg.version = 99
        XCTAssertThrowsError(try ThemePackage.import(try JSONEncoder.aura.encode(pkg)))
    }
}

@MainActor
final class StoreTests: XCTestCase {
    func testPersistsAcrossInstances() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("lib-\(UUID().uuidString).json")
        let a = LibraryStore(url: url)
        var t = ThemeGenerator.randomTheme(seed: 9); t.name = "Persisted"
        a.saveTheme(t)
        a.toggleFavorite(wallpaper: "wp.min-sand")
        a.markViewed(.theme, id: t.id)
        a.setChecklist([0, 2], for: t.id)
        a.updatePreferences { $0.appearance = .dark }
        var w = WidgetDesign.make(kind: .quote, preset: .blackGold); w.text = "Hello"; a.saveWidget(w)
        a.saveNow()
        let b = LibraryStore(url: url)
        XCTAssertEqual(b.userThemes.first?.name, "Persisted")
        XCTAssertTrue(b.isFavorite(wallpaper: "wp.min-sand"))
        XCTAssertEqual(b.recents.first?.itemID, t.id)
        XCTAssertEqual(b.checklist(for: t.id), [0, 2])
        XCTAssertEqual(b.preferences.appearance, .dark)
        XCTAssertEqual(b.userWidgets.first?.text, "Hello")
        b.deleteTheme(id: t.id)
        XCTAssertTrue(b.userThemes.isEmpty)
    }

    func testRecentsAreBoundedAndDeduplicated() {
        let s = LibraryStore(url: FileManager.default.temporaryDirectory.appendingPathComponent("r-\(UUID().uuidString).json"))
        for i in 0..<40 { s.markViewed(.wallpaper, id: "\(i)") }
        s.markViewed(.wallpaper, id: "5")
        XCTAssertEqual(s.recents.count, 24); XCTAssertEqual(s.recents.first?.itemID, "5")
    }
}

final class WidgetStateTests: XCTestCase {
    func testHabitToggleAndFitness() {
        let name = "T-\(UUID().uuidString)"
        WidgetState.toggleHabit(name); XCTAssertTrue(WidgetState.habitsDone().contains(name))
        WidgetState.toggleHabit(name); XCTAssertFalse(WidgetState.habitsDone().contains(name))
        WidgetState.addFitness(2, base: 3)
        XCTAssertNotNil(WidgetState.fitness())
    }
    func testDesignCodable() throws {
        let d = WidgetDesign.make(kind: .habits, preset: .neonCyber)
        XCTAssertEqual(try JSONDecoder().decode(WidgetDesign.self, from: JSONEncoder().encode(d)), d)
    }
}

final class InstallerTests: XCTestCase {
    func testInstallKitWritesWallpapersAndIcons() async throws {
        let theme = BuiltInContent.themes[0]
        let r = try await ThemeInstaller.install(theme, device: DeviceResolution.iPhoneSE.rawValue, addToPhotos: false)
        let fm = FileManager.default
        XCTAssertTrue(fm.fileExists(atPath: r.folder.appendingPathComponent("Home Wallpaper.png").path))
        XCTAssertTrue(fm.fileExists(atPath: r.folder.appendingPathComponent("Lock Wallpaper.png").path))
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: r.folder.appendingPathComponent("Icons").path).count, 18)
        let img = try XCTUnwrap(UIImage(contentsOfFile: r.folder.appendingPathComponent("Home Wallpaper.png").path))
        XCTAssertEqual(img.cgImage?.width, 750)
        try? fm.removeItem(at: r.folder)
    }
}

final class ProfileTests: XCTestCase {
    func testProfileIsValidPlistWithOneClipPerApp() throws {
        let data = try IconProfile.build(pack: BuiltInContent.themes[0].iconPack, apps: AppCatalog.apps, iconSize: 64)
        let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        XCTAssertEqual(plist["PayloadType"] as? String, "Configuration")
        let clips = try XCTUnwrap(plist["PayloadContent"] as? [[String: Any]])
        XCTAssertEqual(clips.count, 18)
        for c in clips {
            XCTAssertEqual(c["PayloadType"] as? String, "com.apple.webClip.managed")
            XCTAssertNotNil(UIImage(data: try XCTUnwrap(c["Icon"] as? Data)))
            XCTAssertFalse((c["URL"] as? String ?? "").isEmpty)
        }
        XCTAssertEqual(Set(clips.compactMap { $0["PayloadUUID"] as? String }).count, 18)
    }

    func testLocalServerServesProfileOnlyOnTokenPath() async throws {
        let body = Data("hello-profile".utf8)
        let url = try await LocalProfileServer.shared.serve(body)
        defer { LocalProfileServer.shared.stop() }
        XCTAssertEqual(url.host, "127.0.0.1")
        let (d, r) = try await URLSession.shared.data(from: url)
        XCTAssertEqual(d, body)
        XCTAssertEqual((r as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Type"), "application/x-apple-aspen-config")
        var other = URLComponents(url: url, resolvingAgainstBaseURL: false)!; other.path = "/nope"
        let (_, r2) = try await URLSession.shared.data(from: other.url!)
        XCTAssertEqual((r2 as? HTTPURLResponse)?.statusCode, 404)
    }
}
