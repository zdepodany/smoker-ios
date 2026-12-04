# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

Smoker is an iOS app (SwiftUI, iOS 26.0+) for tracking cigarette consumption, with a home screen widget/control extension. Comments are in Czech. User-facing text uses **localization keys** (e.g. `"counter.add"`) defined in `Shared/Localizable.xcstrings` (shared by app and widget; source language `cs`, plus `en`) — never hard-code visible strings; add the key with cs + en values to the catalog. Plurals use plural variations in the catalog (see `cigarettesText`). Don't hard-code a locale in formatters.

**Product focus is intentionally narrow: this is an iOS-only cigarette counter, built primarily in SwiftUI, aiming to feel as native as possible — as if Apple made it.** Prefer stock SwiftUI/system components and platform-native idioms (system fonts, SF Symbols, standard navigation/list/form patterns, native animations like `.glassProminent`) over custom UI chrome or cross-platform abstractions. Don't introduce non-Apple frameworks, cross-platform layers (React Native, Flutter, etc.), or third-party UI kits — that would work against the core goal.

**Minimum supported OS is iOS 26+ — this is intentional, not a build-setting accident.** Don't add compatibility shims, availability checks, or fallbacks for older iOS versions, and don't suggest lowering `IPHONEOS_DEPLOYMENT_TARGET` for wider device reach — freely use the newest SwiftUI/WidgetKit APIs (e.g. `.glassProminent`) without gating them.

## Build & run

This is a plain Xcode project (no SPM/CocoaPods/Carthage) — `Smoker.xcodeproj`, no `.xcworkspace`. Shared schemes `Smoker` and `SmokerWidgetExtension` are checked in (`Smoker.xcodeproj/xcshareddata/xcschemes/`); there are no test targets and no CI config in this repo.

Common commands:

```bash
# Build the main app for the simulator
xcodebuild -project Smoker.xcodeproj -scheme Smoker -destination 'generic/platform=iOS Simulator' build

# List available schemes and targets
xcodebuild -list -project Smoker.xcodeproj
```

There are no automated tests in this repo. Verify changes by building and running in the simulator/Xcode.

## Git

- Remote `origin`: `https://github.com/zdepodany/smoker-ios.git` (GitHub).
- `main` je hlavní větev (sleduje `origin/main`); práce probíhá na feature větvích (např. `widgets`) a do `main` se mergují přes pull request.
- **Commit messages: odteď výhradně [Conventional Commits](https://www.conventionalcommits.org/) v angličtině** — `<type>(<scope>): <summary>` v rozkazovacím způsobu, malým písmenem, bez tečky na konci (např. `feat(widget): add medium widget with weekly chart`, `fix(stats): correct monthly average`). Typy: `feat`, `fix`, `refactor`, `perf`, `docs`, `style`, `test`, `build`, `chore`. Starší české commity v historii se nepřepisují.

## Architecture

Two targets share data through an App Group:

- **Smoker** (`Smoker/`) — the main app, `cz.zdenda.Smoker`.
- **SmokerWidget** (`SmokerWidget/`, plus a couple of top-level files `SmokerWidget.swift` / `SmokerWidgetExtension.entitlements` left over from target creation) — a widget/control extension, `cz.zdenda.Smoker.SmokerWidget`.

Both targets share the `group.com.zdepodany.smoker` App Group container (the app also uses the `iCloud.Smoker` CloudKit container) (see `Smoker.entitlements` / `SmokerWidgetExtension.entitlements`). **Widget-only files must never import app-only code and vice versa** — e.g. `SmokerApp.swift` and `SmokerWidget.swift` (top-level) carry explicit Czech comments marking which target they belong to. When adding a new file, check which target(s) it needs to be added to in Xcode (this isn't automatic).

**`Shared/`** je složka sdílená oběma targety (v `project.pbxproj` je synchronizovaná skupina přidaná do app i widgetu): `CigaretteRecord`, `AppGroup`/`WidgetSnapshot`, `SharedModelContainer`, `AddCigaretteIntent`. Kód v ní nesmí importovat nic jen pro app (např. `SwiftUI` views aplikace). Widget extension otevírá store přes `SharedModelContainer.make(cloudKit: false)` — CloudKit v extension nespouštět (těžké, chybí entitlement); container se musí držet silnou referencí, `ModelContext` ho neudrží.

### Data flow (main app)

- `CigaretteRecord` (`Smoker/CigaretteRecord.swift`) — the sole model, a SwiftData `@Model` (`date`). Keep it CloudKit-compatible: default values on every property, no `unique` attributes, no non-optional relationships.
- `SmokerApp` builds one `ModelContainer` stored in the App Group container and synced via SwiftData's built-in CloudKit support (`cloudKitDatabase: .private("iCloud.Smoker")`). There is **no hand-written sync code** and no view model — views use `@Query` and `@Environment(\.modelContext)` directly (`insert`/`delete`/mutate the model). Sync needs the `remote-notification` background mode (`INFOPLIST_KEY_UIBackgroundModes` in build settings).
- Settings (`DailyLimit`, `IsDailyLimitEnabled`, `PackPrice`, `CigarettesPerPack`) are `@AppStorage(..., store: .smoker)` against the shared App Group `UserDefaults` (`AppGroup.swift`). Settings are not synced across devices.
- `ContentView` hosts a 4-tab `TabView` (`Tab { NavigationStack { … } }`) and is the single place that calls `WidgetSnapshot.update` (on record changes and when the scene becomes active).
  - `CounterView` — the main +/- counter, colored by proximity to the daily limit.
  - `StatsView` — `Charts`-based week/month bar chart plus spend/pack summary.
  - `HistoryView` — records grouped by month → day (`DayDetailView` queries one day, edit/delete).
  - `SettingsView` — daily limit toggle, pack price/size.

### Widget target

`SmokerWidget/SmokerWidget.swift` shows today's count vs. the limit. It does **not** use SwiftData: the app writes a snapshot (`TodayCount`, `TodayCountDay`) via `WidgetSnapshot` into the shared `UserDefaults`, and the widget reads it plus `DailyLimit`/`IsDailyLimitEnabled`. If the snapshot's day isn't today the widget shows 0. Keep widget code free of app-only imports.
