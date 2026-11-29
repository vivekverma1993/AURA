# Architecture
```
Aura/            app target          Shared/         compiled into app AND widget
  App/           entry, RootView       ColorHex, SharedStore, WallpaperSpec/Renderer,
  Core/          Models, Services,     WidgetDesign, WidgetCanvas, WidgetIntents,
                 Storage, Utilities    StylePreset, PixelPet, ActivityAttributes
  DesignSystem/  tokens, components, PhoneMockup
  Features/      Discover Wallpapers Widgets Themes IconPacks Studio LiveActivities Settings
WidgetExtension/ widget bundle, intent, timeline provider, Live Activity UI
Tests/ UITests/  XCTest
```
**Principles.** Everything created is a small Codable *recipe* (`WallpaperSpec`, `IconPackSpec`, `WidgetDesign`, `ThemeDefinition`), so it stays editable; renderers are pure functions of a recipe (`WallpaperRenderer`, `IconRenderer`), deterministic across sizes (unit-tested). The app preview and the real widget use the **same** `WidgetCanvas`.

**Persistence.** `LibraryStore` (@Observable, @MainActor) holds one `Snapshot` written atomically to `Application Support/Aura/library.json` (debounced 350 ms, flushed on backgrounding). Imported photos live in `Aura/Images/*.jpg`. Built-in content is code, not stored.

**Data sharing.** `SharedStore` returns the App Group container only when built with `APP_GROUP` (scheme `Aura-AppGroup`, config `Debug-AppGroup`) *and* the container resolves at runtime; otherwise each process uses its own sandbox. Widgets then configure themselves from `AuraWidgetIntent` parameters (preset + hex overrides + content). With App Group on, the intent gains a *Saved Design* entity backed by a mirrored `widget-designs.json`.

**Widgets.** One generic `AuraWidget<K: KindMarker>` per kind (15 gallery entries). Timelines: minute entries (30) for clocks, 30-min entries for battery/progress, otherwise refresh after midnight – all subject to system budgets. Interactive `ToggleHabitIntent` / `AdjustFitnessIntent` store state in `SharedStore.defaults`.

## Theme package format (`.auratheme`)
UTF-8 JSON (UTI `com.aura.theme`, conforms to `public.json`):
```json
{ "format": "aura.theme", "version": 1, "exportedAt": "ISO-8601",
  "theme": { ThemeDefinition: id,name,tagline,palette[5],homeWallpaper,lockWallpaper,iconPack,widgets[],fontDesign,… },
  "assets": { "<file>.jpg": "<base64 bytes>" } }
```
Import validates `format` and rejects `version` > 1, writes assets under fresh names (keys containing `/` or `..` are skipped), assigns a new theme id and returns an editable copy. Procedural wallpapers need no assets.
