# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

Smoker is an iOS app (SwiftUI, iOS 26.0+) for tracking cigarette consumption, with a home screen widget/control extension. UI strings, comments, and locale formatting are in Czech (`cs_CZ`) — keep new user-facing text and comments consistent with this.

**Product focus is intentionally narrow: this is an iOS-only cigarette counter, built primarily in SwiftUI, aiming to feel as native as possible — as if Apple made it.** Prefer stock SwiftUI/system components and platform-native idioms (system fonts, SF Symbols, standard navigation/list/form patterns, native animations like `.glassProminent`) over custom UI chrome or cross-platform abstractions. Don't introduce non-Apple frameworks, cross-platform layers (React Native, Flutter, etc.), or third-party UI kits — that would work against the core goal.

**Minimum supported OS is iOS 26+ — this is intentional, not a build-setting accident.** Don't add compatibility shims, availability checks, or fallbacks for older iOS versions, and don't suggest lowering `IPHONEOS_DEPLOYMENT_TARGET` for wider device reach — freely use the newest SwiftUI/WidgetKit APIs (e.g. `.glassProminent`) without gating them.

## Build & run

This is a plain Xcode project (no SPM/CocoaPods/Carthage) — `Smoker.xcodeproj`, no `.xcworkspace`. There are no checked-in schemes, no test targets, and no CI config in this repo.

Common commands:

```bash
# Build the main app for the simulator
xcodebuild -project Smoker.xcodeproj -scheme Smoker -destination 'generic/platform=iOS Simulator' build

# List available schemes/targets if the above scheme name doesn't resolve
xcodebuild -list -project Smoker.xcodeproj
```

There are no automated tests in this repo. Verify changes by building and running in the simulator/Xcode.

## Architecture

Two targets share data through an App Group:

- **Smoker** (`Smoker/`) — the main app, `cz.zdenda.Smoker`.
- **SmokerWidget** (`SmokerWidget/`, plus a couple of top-level files `SmokerWidget.swift` / `SmokerWidgetExtension.entitlements` left over from target creation) — a widget/control extension, `cz.zdenda.Smoker.SmokerWidget`.

Both targets read/write the same `UserDefaults(suiteName: "group.com.zdepodany.smoker")` App Group container and the same `iCloud.Smoker` CloudKit container (see `Smoker.entitlements` / `SmokerWidgetExtension.entitlements`). **Widget-only files must never import app-only code and vice versa** — e.g. `SmokerApp.swift` and `SmokerWidget.swift` (top-level) carry explicit Czech comments marking which target they belong to. When adding a new file, check which target(s) it needs to be added to in Xcode (this isn't automatic).

### Data flow (main app)

- `CigaretteRecord` (`Smoker/CigaretteRecord.swift`) — the sole model: `id: UUID`, `date: Date`.
- `SmokeViewModel` (`Smoker/SmokeViewModel.swift`) — single `ObservableObject` owned by `ContentView` and passed down to every tab. It is the only place that touches persistence:
  - **Local persistence**: records are JSON-encoded into the shared App Group `UserDefaults` (key `CigaretteRecords`) on every mutation (`save()`/`load()`). Settings (`dailyLimit`, `isDailyLimitEnabled`, `packPrice`, `cigarettesPerPack`) are simple `@Published` properties with `didSet` writing straight to the same `UserDefaults` suite.
  - **CloudKit sync**: every mutation (`addCigarette`, `updateCigarette`, `deleteCigarette`, `resetAll`) also fires a fire-and-forget CloudKit call (`saveToCloud`/`updateCloudRecord`/`deleteFromCloud`/`deleteAllFromCloud`) against `CKContainer(identifier: "iCloud.Smoker").privateCloudDatabase`, record type `"CigaretteRecord"`. There is no conflict resolution — `fetchFromCloud()` (called on init and via the manual "Synchronizovat s iCloudem" button in Settings) simply overwrites local `records` with whatever CloudKit returns and re-saves to `UserDefaults`. Keep this local-write-then-cloud-write ordering when adding new mutating operations, and remember local state can diverge from CloudKit until the next sync.
- `ContentView` hosts a 4-tab `TabView`, each tab wrapped in its own `NavigationView`, all sharing the one `SmokeViewModel` instance:
  - `CounterView` — the main +/- counter, colored by proximity to `dailyLimit`.
  - `StatsView` — `Charts`-based week/month bar chart plus spend/pack summary (`packPrice` × `cigarettesPerPack`).
  - `HistoryView` — records grouped by month → day (`DayDetailView` for per-record edit/delete).
  - `SettingsView` — daily limit toggle, pack price/size, manual CloudKit sync trigger.

### Widget target

Currently mostly Xcode-generated boilerplate (`AppIntent.swift`, `SmokerWidget/SmokerWidget.swift`, `SmokerWidgetControl.swift`) and not yet wired to real app data — the top-level `SmokerWidget.swift` defines a `SmokerEntry` (`todayCount`, `dailyLimit`) that nothing currently populates. When implementing the real widget, read `todayCount`/`dailyLimit` from the shared App Group `UserDefaults` (same suite/keys as `SmokeViewModel`) rather than duplicating persistence logic.
