import Photos
import UIKit

enum PhotoLibrary {
    enum SaveError: LocalizedError {
        case denied, failed
        var errorDescription: String? {
            switch self {
            case .denied: "Aura needs permission to add photos. Enable it in Settings › Aura › Photos."
            case .failed: "The image could not be saved."
            }
        }
    }

    static func save(_ image: UIImage) async throws {
        guard let data = image.pngData() else { throw SaveError.failed }
        try await save(data: data)
    }

    static func save(data: Data) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw SaveError.denied }
        try await PHPhotoLibrary.shared().performChanges {
            let req = PHAssetCreationRequest.forAsset()
            req.addResource(with: .photo, data: data, options: nil)
        }
    }
}

/// Writes exports to a temp folder and hands back URLs for ShareLink / file export.
enum ExportFiles {
    static func tempDirectory(_ name: String) -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("AuraExports", isDirectory: true).appendingPathComponent(name, isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func writePNG(_ image: UIImage, name: String) -> URL? {
        let dir = tempDirectory("single-" + UUID().uuidString.prefix(6))
        let url = dir.appendingPathComponent(sanitized(name) + ".png")
        guard let data = image.pngData() else { return nil }
        do { try data.write(to: url); return url } catch { return nil }
    }

    /// Writes all icons of a pack as 1024px PNGs and zips them (via NSFileCoordinator's `.forUploading`).
    static func iconPackZip(pack: IconPackSpec, bleed: Bool = true) -> URL? {
        let dir = tempDirectory(sanitized(pack.name))
        for app in AppCatalog.apps {
            let img = IconRenderer.render(app: app, pack: pack, size: 1024, bleed: bleed)
            if let d = img.pngData() { try? d.write(to: dir.appendingPathComponent("\(app.name).png")) }
        }
        return zip(directory: dir)
    }

    static func zip(directory: URL) -> URL? {
        var result: URL?
        var err: NSError?
        NSFileCoordinator().coordinate(readingItemAt: directory, options: .forUploading, error: &err) { zipURL in
            let dest = directory.deletingLastPathComponent().appendingPathComponent(directory.lastPathComponent + ".zip")
            try? FileManager.default.removeItem(at: dest)
            do { try FileManager.default.copyItem(at: zipURL, to: dest); result = dest } catch { result = nil }
        }
        return result
    }

    static func sanitized(_ s: String) -> String {
        let bad = CharacterSet(charactersIn: "/\\:?*\"<>|")
        let t = s.components(separatedBy: bad).joined(separator: "-").trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? "Aura" : t
    }
}
