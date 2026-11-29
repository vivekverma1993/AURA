# iOS limitations & how Aura handles them
| Limitation | Aura's behavior |
|---|---|
| Apps cannot set wallpapers | Saves a full-resolution PNG to Photos; in-app guide for Settings › Wallpaper |
| Apps cannot replace app icons | Exports icons; guide for Shortcuts "Open App" → Add to Home Screen. Launching a custom icon shows a brief Shortcuts banner (iOS) |
| Themes cannot be applied automatically | Per-theme manual checklist with shortcuts to each action |
| Widget refresh is budgeted | Timeline entries only; no real-time/animated claims. Digital clocks (layout 0) use system-driven `Text(date, style: .time)`. Analog second hand advances with the timeline (~1/min) |
| Lock-screen widgets are tinted by iOS | Custom colors/backgrounds apply to home widgets only |
| Widget outer corner shape is fixed | "Corner radius" styles an inner border line |
| Widgets can't read Health data | Fitness values are entered manually (+ button on widget) |
| Battery in widgets | Sampled once per timeline generation via `UIDevice`; shows "—" if unavailable (common in Simulator) |
| Widgets can't pick photos | Photos shown in widgets require shared storage (see below) |
| Live Activities | Controlled by iOS (8 h max, static sprite; no continuous animation). Editor disabled when Activities are off |
| File protection before first unlock | Library reload retries when the scene becomes active |

## Provisioning (free Personal Team vs paid)
| Feature | Free Personal Team | Notes |
|---|---|---|
| App + WidgetKit extension install | ✅ | 7-day profile; re-run from Xcode to renew; max 3 apps per device |
| App Intents configurable widgets, interactive buttons | ✅ | No entitlement needed |
| Live Activities | ✅ (expected) | Only `NSSupportsLiveActivities`; no push |
| **App Groups** (saved designs & photos → widgets) | ❌ Do not use scheme **Aura-AppGroup** | Free Personal Teams typically cannot register App Groups; signing fails. Stay on scheme **Aura** |

**Without App Groups** (default / free team): saved widget designs and personal photos do not reach real widgets; the widget's own *Edit Widget* screen (style preset, hex colors, font, size, alignment, padding, border, decoration, opacity, layout, text/date/habits) carries customization, and the in-app editor has a "Widget Settings" tab that prints the matching values. Photo/collage widgets use procedural artwork. Habit/fitness counters live in the widget sandbox and aren't visible to the app.

**With App Groups** (scheme `Aura-AppGroup`, paid team that can register `group.<prefix>.aura`): Saved Design is forced to the widget's registered kind (so a Clock slot never shows Habits UI); designs + photos are shared. **Release builds still omit App Group** unless you add a Release-AppGroup config.

## Remaining limitations (not bugs)
- No physical-device or Dynamic Island verification in this environment
- System widget gallery visual QA still manual
- Instruments memory/perf profiling not run
- VoiceOver audited in code (labels/traits) but not on a physical device with a screen reader
- `AURA_BUNDLE_PREFIX` must **not** already end in `.aura` (see DEVICE_INSTALLATION.md)

Simulator-verified: Debug build, 22 unit tests, UI tests for theme create + wallpaper editor + tab content.
