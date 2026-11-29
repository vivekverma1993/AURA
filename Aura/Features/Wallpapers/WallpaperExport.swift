import UIKit

enum WallpaperExport {
    static func pixelSize(for raw: String) -> CGSize {
        (DeviceResolution(rawValue: raw) ?? .iPhone17Pro).pixels
    }

    /// Renders on a background thread at full device resolution.
    static func image(for spec: WallpaperSpec, device: String) async -> UIImage {
        let size = pixelSize(for: device)
        return await Task.detached(priority: .userInitiated) { WallpaperRenderer.render(spec, pixelSize: size) }.value
    }
}
