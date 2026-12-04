# Smoker

A simple, native iOS app for tracking how many cigarettes you smoke a day — with a daily limit, statistics, history, iCloud sync and Home Screen / Lock Screen / Control Center widgets.

The goal is an app that feels like it was made by Apple: stock SwiftUI components, SF Symbols, system fonts and platform idioms, no third-party dependencies.

## Features

- **Counter** — add or remove a cigarette with one tap; the number turns green / orange / red as you approach or exceed your daily limit.
- **Statistics** — weekly and monthly bar charts, daily average, packs smoked and money spent.
- **History** — all records grouped by month and day; edit the time or delete any entry.
- **Settings** — optional daily limit, pack price and pack size.
- **Widgets** — today's count vs. limit on the Home Screen and Lock Screen, plus a "+1" button that logs a cigarette without opening the app (also available as a Control Center control, Action button or Siri shortcut).
- **iCloud sync** — records sync automatically across your devices.
- **Accessibility & localization** — VoiceOver, Dynamic Type, Reduce Motion and Increased Contrast support; Czech and English.

## Tech stack

| Area | Technology |
| --- | --- |
| UI | SwiftUI (iOS 26+, Liquid Glass) |
| Persistence | SwiftData |
| Sync | CloudKit via SwiftData's built-in integration (private database) |
| Charts | Swift Charts |
| Widgets | WidgetKit (home/lock screen widgets, Control Center control) |
| Quick actions | App Intents |
| Localization | String Catalog (`Localizable.xcstrings`) with plural variations |

No external packages — Apple frameworks only.

## How it works

```
            iCloud (CloudKit)
                   ▲
                   │ sync
 Smoker app ──▶ SwiftData store ◀── "+1" intent (widget / Control Center)
     │          (App Group)
     │ today's count
     ▼
 shared UserDefaults ──▶ widget
   (App Group)
```

- **One model.** Every cigarette is a single `CigaretteRecord` with a timestamp. Counts, averages and spending are all computed from these records.
- **No view model, no sync code.** Views read data with `@Query` and write through `modelContext`; SwiftData takes care of persistence and CloudKit takes care of syncing.
- **Shared storage.** The app and the widget extension share an App Group. The SwiftData store and the settings (`@AppStorage`) live there, so the "+1" intent can insert a record directly from the widget.
- **Lightweight widget.** The widget doesn't query the database; the app writes a small snapshot of today's count into shared `UserDefaults` and asks WidgetKit to reload.
- **Shared code** (`Shared/`) — the model, storage setup, the "+1" intent, limit status logic and the string catalog are compiled into both targets.

## Project structure

```
Smoker/          Main app: tabs (Counter, Stats, History, Settings) and app entry point
SmokerWidget/    Widget extension: widget views and Control Center control
Shared/          Code and resources used by both targets
ROADMAP.md       Planned improvements
```

## Building

Requires Xcode 26 and an iOS 26 simulator or device.

```bash
xcodebuild -project Smoker.xcodeproj -scheme Smoker -destination 'generic/platform=iOS Simulator' build
```

Or open `Smoker.xcodeproj` in Xcode and run the **Smoker** scheme. iCloud sync and the App Group require a signing team with the matching capabilities.
