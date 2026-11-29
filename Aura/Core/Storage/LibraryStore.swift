import Foundation
import Observation
import UIKit

/// Single source of truth for everything the user creates. Codable JSON on disk, written atomically.
@Observable @MainActor
final class LibraryStore {
    struct Snapshot: Codable {
        var themes: [ThemeDefinition] = []
        var wallpapers: [WallpaperSpec] = []
        var widgetDesigns: [WidgetDesign] = []
        var iconPacks: [IconPackSpec] = []
        var favoriteWallpapers: [String] = []
        var favoriteThemes: [String] = []
        var recents: [RecentItem] = []
        var checklist: [String: [Int]] = [:]
        var preferences = Preferences()
    }

    private(set) var snapshot = Snapshot()
    /// Set when the on-disk library could not be decoded; surfaced once in Settings / Studio.
    private(set) var loadError: String?
    private(set) var lastSaveFailed = false
    private let url: URL
    private var saveTask: Task<Void, Never>?
    private var didFailInitialLoad = false

    nonisolated static var defaultURL: URL { SharedStore.rootDirectory.appendingPathComponent("library.json") }

    init(url: URL = LibraryStore.defaultURL) {
        self.url = url
        loadFromDisk()
        Haptics.enabled = snapshot.preferences.hapticsEnabled
    }

    /// Re-attempt load after first unlock (file-protection) or if the initial read failed.
    func reloadIfNeeded() {
        guard didFailInitialLoad || FileManager.default.fileExists(atPath: url.path) && snapshot.themes.isEmpty && snapshot.wallpapers.isEmpty && snapshot.widgetDesigns.isEmpty && snapshot.iconPacks.isEmpty else { return }
        let previous = snapshot
        loadFromDisk()
        if loadError == nil, (snapshot.themes.count + snapshot.wallpapers.count + snapshot.widgetDesigns.count) > (previous.themes.count + previous.wallpapers.count + previous.widgetDesigns.count) {
            Haptics.enabled = snapshot.preferences.hapticsEnabled
        }
    }

    private func loadFromDisk() {
        guard FileManager.default.fileExists(atPath: url.path) else {
            didFailInitialLoad = false
            loadError = nil
            return
        }
        do {
            let data = try Data(contentsOf: url)
            do {
                var s = try JSONDecoder.aura.decode(Snapshot.self, from: data)
                s.themes = s.themes.map { $0.normalized() }
                snapshot = s
                loadError = nil
                didFailInitialLoad = false
            } catch {
                // Keep a corrupt file so the user can still recover it via Files / AirDrop.
                let backup = url.deletingLastPathComponent().appendingPathComponent("library.corrupt-\(Int(Date().timeIntervalSince1970)).json")
                try? FileManager.default.copyItem(at: url, to: backup)
                loadError = "Couldn’t read your library. A backup was kept next to library.json."
                didFailInitialLoad = true
            }
        } catch {
            // Common right after reboot before first unlock when completeFileProtection is set.
            loadError = "Library temporarily unavailable (device may still be locked)."
            didFailInitialLoad = true
        }
    }

    // MARK: Reads
    var userThemes: [ThemeDefinition] { snapshot.themes }
    var allThemes: [ThemeDefinition] { BuiltInContent.themes + snapshot.themes }
    var userWallpapers: [WallpaperSpec] { snapshot.wallpapers }
    var allWallpapers: [WallpaperSpec] { BuiltInContent.wallpapers + snapshot.wallpapers }
    var userWidgets: [WidgetDesign] { snapshot.widgetDesigns }
    var userIconPacks: [IconPackSpec] { snapshot.iconPacks }
    /// Built-in packs deduped by visual style fingerprint, then user packs.
    var allIconPacks: [IconPackSpec] {
        var seen = Set<String>()
        var builtIns: [IconPackSpec] = []
        for pack in BuiltInContent.themes.map(\.iconPack) {
            let key = "\(pack.style.shape.rawValue)-\(pack.style.fill.rawValue)-\(pack.style.colors.joined())-\(pack.style.foreground)"
            guard seen.insert(key).inserted else { continue }
            builtIns.append(pack)
        }
        return builtIns + snapshot.iconPacks
    }
    var preferences: Preferences { snapshot.preferences }
    var recents: [RecentItem] { snapshot.recents }

    func theme(id: String) -> ThemeDefinition? { allThemes.first { $0.id == id } }
    func wallpaper(id: String) -> WallpaperSpec? { allWallpapers.first { $0.id == id } }
    func isFavorite(wallpaper id: String) -> Bool { snapshot.favoriteWallpapers.contains(id) }
    func isFavorite(theme id: String) -> Bool { snapshot.favoriteThemes.contains(id) }
    func checklist(for themeID: String) -> Set<Int> { Set(snapshot.checklist[themeID] ?? []) }

    // MARK: Mutations
    func saveTheme(_ t: ThemeDefinition) {
        var t = t.normalized(); t.modifiedAt = Date(); t.isBuiltIn = false
        if let i = snapshot.themes.firstIndex(where: { $0.id == t.id }) { snapshot.themes[i] = t } else { snapshot.themes.insert(t, at: 0) }
        changed()
    }
    func deleteTheme(id: String) {
        guard let t = snapshot.themes.first(where: { $0.id == id }) else { return }
        snapshot.themes.removeAll { $0.id == id }
        cleanupImages(for: [t])
        changed()
    }
    func saveWallpaper(_ w: WallpaperSpec) {
        var w = w; w.isBuiltIn = false
        if let i = snapshot.wallpapers.firstIndex(where: { $0.id == w.id }) { snapshot.wallpapers[i] = w } else { snapshot.wallpapers.insert(w, at: 0) }
        changed()
    }
    func deleteWallpaper(id: String) {
        if let w = snapshot.wallpapers.first(where: { $0.id == id }), let f = w.photoFile, !isImageReferenced(f, excludingWallpaper: id) { SharedStore.deleteImage(named: f) }
        snapshot.wallpapers.removeAll { $0.id == id }
        snapshot.favoriteWallpapers.removeAll { $0 == id }
        changed()
    }
    func saveWidget(_ d: WidgetDesign) {
        var d = d; d.isBuiltIn = false
        if let i = snapshot.widgetDesigns.firstIndex(where: { $0.id == d.id }) { snapshot.widgetDesigns[i] = d } else { snapshot.widgetDesigns.insert(d, at: 0) }
        changed()
    }
    func deleteWidget(id: String) { snapshot.widgetDesigns.removeAll { $0.id == id }; changed() }
    func saveIconPack(_ p: IconPackSpec) {
        var p = p; p.isBuiltIn = false
        if let i = snapshot.iconPacks.firstIndex(where: { $0.id == p.id }) { snapshot.iconPacks[i] = p } else { snapshot.iconPacks.insert(p, at: 0) }
        changed()
    }
    func deleteIconPack(id: String) { snapshot.iconPacks.removeAll { $0.id == id }; changed() }

    func toggleFavorite(wallpaper id: String) {
        if let i = snapshot.favoriteWallpapers.firstIndex(of: id) { snapshot.favoriteWallpapers.remove(at: i) } else { snapshot.favoriteWallpapers.append(id) }
        changed()
    }
    func toggleFavorite(theme id: String) {
        if let i = snapshot.favoriteThemes.firstIndex(of: id) { snapshot.favoriteThemes.remove(at: i) } else { snapshot.favoriteThemes.append(id) }
        changed()
    }
    func markViewed(_ kind: RecentItem.Kind, id: String) {
        snapshot.recents.removeAll { $0.kind == kind && $0.itemID == id }
        snapshot.recents.insert(RecentItem(kind: kind, itemID: id, date: Date()), at: 0)
        if snapshot.recents.count > 24 { snapshot.recents.removeLast(snapshot.recents.count - 24) }
        scheduleSave()
    }
    func clearRecents() { snapshot.recents = []; changed() }
    func setChecklist(_ items: Set<Int>, for themeID: String) { snapshot.checklist[themeID] = Array(items).sorted(); changed() }
    func updatePreferences(_ transform: (inout Preferences) -> Void) {
        transform(&snapshot.preferences)
        Haptics.enabled = snapshot.preferences.hapticsEnabled
        changed()
    }

    /// Imports a photo into the shared images folder and returns its file name.
    func importImage(_ image: UIImage) -> String? { SharedStore.saveImage(image) }

    // MARK: Persistence
    private func changed() { scheduleSave() }

    private func mirrorWidgets() {
        // Widgets can only see these when an App Group container is available.
        // Mirrored together with library.json in `saveNow` so a crash can't desync the two.
        let fromThemes = snapshot.themes.flatMap(\.widgets) + BuiltInContent.themes.flatMap(\.widgets)
        SharedStore.writeDesigns(snapshot.widgetDesigns + fromThemes)
    }

    func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    /// Synchronous flush. Also called when the app moves to the background.
    @discardableResult
    func saveNow() -> Bool {
        saveTask?.cancel()
        mirrorWidgets()
        do {
            let data = try JSONEncoder.aura.encode(snapshot)
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            lastSaveFailed = false
            return true
        } catch {
            lastSaveFailed = true
            return false
        }
    }

    // MARK: Image bookkeeping
    private func cleanupImages(for themes: [ThemeDefinition]) {
        let files = Set(themes.flatMap { ThemePackage.referencedImages(in: $0) })
        for f in files where !isImageReferenced(f, excludingTheme: themes.map(\.id)) { SharedStore.deleteImage(named: f) }
    }
    private func isImageReferenced(_ file: String, excludingWallpaper wid: String? = nil, excludingTheme tids: [String] = []) -> Bool {
        if snapshot.wallpapers.contains(where: { $0.id != wid && $0.photoFile == file }) { return true }
        if snapshot.themes.contains(where: { !tids.contains($0.id) && ThemePackage.referencedImages(in: $0).contains(file) }) { return true }
        return snapshot.widgetDesigns.contains { $0.bgPhotoFile == file || $0.photoFiles.contains(file) }
    }
}

extension JSONEncoder {
    static var aura: JSONEncoder { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; e.outputFormatting = [.prettyPrinted, .sortedKeys]; return e }
}
extension JSONDecoder {
    static var aura: JSONDecoder { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }
}
