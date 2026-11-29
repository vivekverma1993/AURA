# Implementation plan
Environment found: Xcode 27.2, Swift 6.4, iOS 27.2 SDK, simulators iPhone 17/18 Pro etc., no signing identities, XcodeGen installed via Homebrew (project is generated from `project.yml`).

1. **Foundation** – project.yml (app, widget extension, unit + UI tests, 3 build configs), design system, models, `LibraryStore` JSON persistence, custom tab bar.
2. **Wallpapers** – deterministic Core Graphics renderer + Core Image post-processing, library, detail, editor, Photos export.
3. **Themes & icons** – 16 themes, icon renderer/editor, phone mockups, install checklist, guides.
4. **Widgets** – shared `WidgetCanvas` used by app preview and extension; `AuraWidgetIntent` parameters; interactive intents; `SharedStore` abstraction with App-Group config.
5. **Studio** – theme editor, palette extraction (k-means), generator/randomizer, package import/export.
6. **Optional** – ActivityKit Live Activity + Dynamic Island.
7. **QA** – 20 unit tests, 3 UI tests, build in both configurations, simulator screenshots, docs.
