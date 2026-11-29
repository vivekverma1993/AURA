import Foundation
import UIKit

/// Data-sharing abstraction between the app and the widget extension.
///
/// * Built with the `Debug-AppGroup` configuration (+ a signing setup that supports App Groups) the
///   app and widgets share one container: saved designs and imported photos reach the widgets.
/// * In the default configuration (free Personal Team friendly) there is no shared container.
///   `isSharedAvailable` is false, widgets are configured purely through their App Intent
///   parameters and bundled/procedural artwork, and interactive state lives in the widget's own sandbox.
enum SharedStore {
    static var groupID: String? { Bundle.main.object(forInfoDictionaryKey: "AuraAppGroup") as? String }

    static var sharedContainerURL: URL? {
        #if APP_GROUP
        guard let id = groupID else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
        #else
        return nil
        #endif
    }

    static var isSharedAvailable: Bool { sharedContainerURL != nil }

    static var defaults: UserDefaults {
        #if APP_GROUP
        if let id = groupID, sharedContainerURL != nil, let d = UserDefaults(suiteName: id) { return d }
        #endif
        return .standard
    }

    /// Root directory for persisted data (shared container when available, else the process' own Application Support).
    static var rootDirectory: URL {
        let base = sharedContainerURL ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("Aura", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var imagesDirectory: URL {
        let dir = rootDirectory.appendingPathComponent("Images", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: Images
    @discardableResult
    static func saveImage(_ image: UIImage, name: String = UUID().uuidString, maxDimension: CGFloat = 2400) -> String? {
        let scaled = image.downscaled(maxDimension: maxDimension)
        guard let data = scaled.jpegData(compressionQuality: 0.88) else { return nil }
        let file = name.hasSuffix(".jpg") ? name : name + ".jpg"
        do { try data.write(to: imagesDirectory.appendingPathComponent(file), options: .atomic); return file } catch { return nil }
    }

    static func loadImage(named file: String) -> UIImage? {
        UIImage(contentsOfFile: imagesDirectory.appendingPathComponent(file).path)
    }

    static func deleteImage(named file: String) {
        try? FileManager.default.removeItem(at: imagesDirectory.appendingPathComponent(file))
    }

    // MARK: Widget designs (mirrored by the app so widgets can offer them in "Saved Design")
    private static var designsURL: URL { rootDirectory.appendingPathComponent("widget-designs.json") }

    static func writeDesigns(_ designs: [WidgetDesign]) {
        guard isSharedAvailable, let data = try? JSONEncoder().encode(designs) else { return }
        try? data.write(to: designsURL, options: .atomic)
    }

    static func readDesigns() -> [WidgetDesign] {
        guard isSharedAvailable, let data = try? Data(contentsOf: designsURL) else { return [] }
        return (try? JSONDecoder().decode([WidgetDesign].self, from: data)) ?? []
    }
}

extension UIImage {
    func downscaled(maxDimension: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return self }
        let k = maxDimension / longest
        let newSize = CGSize(width: size.width * k, height: size.height * k)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}
