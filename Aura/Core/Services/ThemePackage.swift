import Foundation
import UniformTypeIdentifiers

extension UTType {
    /// `.auratheme` — a JSON document, declared in Info.plist.
    static let auraTheme = UTType(exportedAs: "com.aura.theme", conformingTo: .json)
}

/// Documented local theme package format (see ARCHITECTURE.md › Theme package format).
struct ThemePackage: Codable {
    static let formatID = "aura.theme"
    static let currentVersion = 1

    var format: String = ThemePackage.formatID
    var version: Int = ThemePackage.currentVersion
    var exportedAt: Date = Date()
    var theme: ThemeDefinition
    /// Imported photos referenced by the theme, keyed by file name (base64 in JSON).
    var assets: [String: Data] = [:]

    enum PackageError: LocalizedError {
        case notATheme, unsupportedVersion(Int)
        var errorDescription: String? {
            switch self {
            case .notATheme: "This file is not an Aura theme package."
            case .unsupportedVersion(let v): "This theme was made with a newer version of Aura (format v\(v))."
            }
        }
    }

    static func referencedImages(in theme: ThemeDefinition) -> Set<String> {
        var files = Set<String>()
        for w in [theme.homeWallpaper, theme.lockWallpaper] { if let f = w.photoFile { files.insert(f) } }
        for d in theme.widgets {
            if let f = d.bgPhotoFile { files.insert(f) }
            files.formUnion(d.photoFiles)
            if let f = d.bgWallpaper?.photoFile { files.insert(f) }
        }
        for o in theme.iconPack.overrides.values { if let f = o.imageFile { files.insert(f) } }
        return files
    }

    static func export(_ theme: ThemeDefinition) throws -> Data {
        var pkg = ThemePackage(theme: theme)
        for f in referencedImages(in: theme) {
            let url = SharedStore.imagesDirectory.appendingPathComponent(f)
            if let d = try? Data(contentsOf: url) { pkg.assets[f] = d }
        }
        return try JSONEncoder.aura.encode(pkg)
    }

    static func exportFile(_ theme: ThemeDefinition) -> URL? {
        guard let data = try? export(theme) else { return nil }
        let dir = ExportFiles.tempDirectory("theme-" + UUID().uuidString.prefix(6))
        let url = dir.appendingPathComponent(ExportFiles.sanitized(theme.name) + ".auratheme")
        do { try data.write(to: url); return url } catch { return nil }
    }

    /// Decodes a package, restores its images (renamed to avoid collisions) and returns a *new* editable theme.
    static func `import`(_ data: Data) throws -> ThemeDefinition {
        guard let pkg = try? JSONDecoder.aura.decode(ThemePackage.self, from: data), pkg.format == formatID else { throw PackageError.notATheme }
        guard pkg.version <= currentVersion else { throw PackageError.unsupportedVersion(pkg.version) }
        var theme = pkg.theme
        var rename: [String: String] = [:]
        for (file, bytes) in pkg.assets {
            let new = UUID().uuidString + ".jpg"
            // Reject path tricks in untrusted package keys.
            guard !file.contains("/"), !file.contains("..") else { continue }
            try bytes.write(to: SharedStore.imagesDirectory.appendingPathComponent(new), options: .atomic)
            rename[file] = new
        }
        func r(_ f: String?) -> String? { f.map { rename[$0] ?? $0 } }
        for i in 0..<2 {
            if i == 0 { theme.homeWallpaper.photoFile = r(theme.homeWallpaper.photoFile) } else { theme.lockWallpaper.photoFile = r(theme.lockWallpaper.photoFile) }
        }
        theme.widgets = theme.widgets.map { var d = $0; d.bgPhotoFile = r(d.bgPhotoFile); d.photoFiles = d.photoFiles.compactMap { r($0) }; if var bg = d.bgWallpaper { bg.photoFile = r(bg.photoFile); d.bgWallpaper = bg }; return d }
        theme.iconPack.overrides = theme.iconPack.overrides.mapValues { var o = $0; o.imageFile = r(o.imageFile); return o }
        theme.id = UUID().uuidString
        theme.isBuiltIn = false
        theme.modifiedAt = Date()
        return theme
    }
}
