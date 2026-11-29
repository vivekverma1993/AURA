# Aura

A personal iOS customization studio (Themie / Color Widgets / Widgetsmith-style) built with SwiftUI, WidgetKit, App Intents and ActivityKit. Fully offline, no backend, no accounts, no ads, no analytics, zero third-party dependencies.

**Tabs:** Discover · Wallpapers · Widgets · Themes · My Studio

| Area | What works |
|---|---|
| Wallpapers | 14 categories, ~60 procedural wallpapers, search/filter/favorites, full editor (17 patterns, palette, brightness/contrast/saturation, blur, grain, gradient overlay, photo import + crop/zoom), home/lock mockups, save to Photos / share at device resolutions |
| Widgets | 15 widget kinds × small/medium/large + lock-screen families, live in-app preview, App-Intent customization, interactive habit & fitness buttons, battery, countdown, calendar… |
| Themes | 16 original themes (12 starters + 4 seasonal), full-phone previews, per-theme install checklist (persisted), duplicate, export/import `.auratheme` |
| Icons | 18-app icon generator (shape, fill, glass, mono, minimal, border, shadow, per-app overrides, own images), export single/zip, Shortcuts guide |
| Studio | Create/duplicate/edit themes, randomizer, palette extraction from photos, auto-coordinated designs |
| Live Activities | Experimental countdown/focus/workout timers with Dynamic Island + pixel companion |

## Build
```bash
brew install xcodegen      # once
xcodegen generate          # creates Aura.xcodeproj from project.yml
open Aura.xcodeproj
```
Or CLI: `xcodebuild -project Aura.xcodeproj -scheme Aura -destination 'platform=iOS Simulator,name=iPhone 17' test CODE_SIGNING_ALLOWED=NO`

Requires Xcode 26+ (developed on Xcode 27.2 / Swift 6.4, Swift 5 language mode). Deployment target iOS 18.0. Use scheme **Aura** on a free Apple ID; **Aura-AppGroup** needs a paid team.

Install on your iPhone: see [DEVICE_INSTALLATION.md](DEVICE_INSTALLATION.md). Limits of iOS: [IOS_LIMITATIONS.md](IOS_LIMITATIONS.md). Design: [ARCHITECTURE.md](ARCHITECTURE.md). Status: [PROGRESS.md](PROGRESS.md). Simulator screenshots: `docs/screenshots/`.
