import UIKit

/// One-tap "install kit": renders everything a theme needs, writes it to a visible
/// `Files › On My iPhone › Aura › <Theme>` folder and adds the wallpapers to Photos.
/// (iOS gives apps no API to *apply* wallpapers or icons, so the last tap is still the user's.)
enum ThemeInstaller {
    struct Result { let folder: URL; let iconCount: Int; let savedToPhotos: Bool; let photosError: String? }

    static var rootFolder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Aura", isDirectory: true)
    }

    static func folder(for theme: ThemeDefinition) -> URL {
        rootFolder.appendingPathComponent(ExportFiles.sanitized(theme.name), isDirectory: true)
    }

    @discardableResult
    static func install(_ theme: ThemeDefinition, device: String, addToPhotos: Bool = true) async throws -> Result {
        let dir = folder(for: theme)
        let fm = FileManager.default
        try? fm.removeItem(at: dir)
        let iconsDir = dir.appendingPathComponent("Icons", isDirectory: true)
        try fm.createDirectory(at: iconsDir, withIntermediateDirectories: true)

        let size = WallpaperExport.pixelSize(for: device)
        let (home, lock, icons) = await Task.detached(priority: .userInitiated) { () -> (UIImage, UIImage, [(String, UIImage)]) in
            let h = WallpaperRenderer.render(theme.homeWallpaper, pixelSize: size)
            let l = WallpaperRenderer.render(theme.lockWallpaper, pixelSize: size)
            let i = AppCatalog.apps.map { ($0.name, IconRenderer.render(app: $0, pack: theme.iconPack, size: 1024, bleed: true)) }
            return (h, l, i)
        }.value

        try home.pngData()?.write(to: dir.appendingPathComponent("Home Wallpaper.png"))
        try lock.pngData()?.write(to: dir.appendingPathComponent("Lock Wallpaper.png"))
        for (name, img) in icons { try img.pngData()?.write(to: iconsDir.appendingPathComponent("\(name).png")) }
        try """
        \(theme.name) — made with Aura
        Home Wallpaper.png / Lock Wallpaper.png: Settings › Wallpaper › Add New Wallpaper › Photos.
        Icons/: use with Shortcuts › Open App › Add to Home Screen › choose icon.
        """.write(to: dir.appendingPathComponent("README.txt"), atomically: true, encoding: .utf8)

        var saved = false, err: String?
        if addToPhotos {
            do { try await PhotoLibrary.save(home); try await PhotoLibrary.save(lock); saved = true }
            catch { err = error.localizedDescription }
        }
        return Result(folder: dir, iconCount: icons.count, savedToPhotos: saved, photosError: err)
    }

    /// Deep link that opens the Files app at the folder.
    static func filesURL(for folder: URL) -> URL? {
        URL(string: "shareddocuments://" + folder.path)
    }
}
