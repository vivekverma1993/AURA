import XCTest

final class AuraUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch() -> XCUIApplication { let a = XCUIApplication(); a.launch(); return a }
    private func shot(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let at = XCTAttachment(screenshot: shot); at.name = name; at.lifetime = .keepAlways; add(at)
        // Also write into the workspace for visual review (relative path is resolved from the test host CWD).
        let url = URL(fileURLWithPath: "docs/screenshots/\(name).png")
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? shot.pngRepresentation.write(to: url)
    }

    func testAllFiveTabsWork() {
        let app = launch()
        let titles = ["discover": "Aura", "wallpapers": "Wallpapers", "widgets": "Widgets", "themes": "Themes", "studio": "My Studio"]
        for t in ["discover", "wallpapers", "widgets", "themes", "studio"] {
            let b = app.buttons["tab.\(t)"]
            XCTAssertTrue(b.waitForExistence(timeout: 5), t)
            b.tap()
            // Prefer content proof over isSelected — custom tab bars don't always expose UIKit selection reliably.
            if t == "discover" {
                XCTAssertTrue(app.staticTexts["Aura"].waitForExistence(timeout: 3), t)
            } else if let title = titles[t] {
                XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 3) || app.staticTexts[title].waitForExistence(timeout: 1), t)
            }
            shot(t)
        }
    }

    func testCreateAndSaveRandomTheme() {
        let app = launch()
        app.buttons["tab.studio"].tap()
        app.buttons["studio.Randomize"].tap()
        let name = app.textFields["themeEditor.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap(); name.clearAndType("UITest Theme")
        shot("theme-editor")
        app.buttons["themeEditor.save"].tap()
        XCTAssertTrue(app.staticTexts["UITest Theme"].waitForExistence(timeout: 5))
    }

    func testOpenWallpaperAndEditor() {
        let app = launch()
        app.buttons["tab.wallpapers"].tap()
        app.buttons["wallpapers.add"].tap()
        app.buttons["Generate new"].tap()
        XCTAssertTrue(app.buttons["wallpaperEditor.save"].waitForExistence(timeout: 5))
        shot("wallpaper-editor")
        app.buttons["wallpaperEditor.save"].tap()
    }
}

extension XCUIElement {
    func clearAndType(_ text: String) {
        guard let s = value as? String else { typeText(text); return }
        typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: s.count)); typeText(text)
    }
}
