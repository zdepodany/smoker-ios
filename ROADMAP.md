# ROADMAP.md

Přehled možných vylepšení appky Smoker. Řazeno zhruba podle dopadu; položky se odškrtávají, jak je odbavujeme.

## 🔴 Před vydáním na App Store

- [ ] **`aps-environment` = `development`** v `Smoker.entitlements` — před App Store buildem přepnout na `production`.
- [ ] **Deploy CloudKit schématu do produkce** — SwiftData si schéma vytváří jen v development prostředí; v CloudKit Console udělat „Deploy Schema to Production". Starý record type `CigaretteRecord` (z ruční synchronizace) lze smazat.
- [ ] **Ověřit sync na dvou zařízeních** — přechod na SwiftData + CloudKit zatím nebyl vyzkoušený za běhu (přidání / úprava / smazání, offline → online).

## 🟡 Widget a rychlé akce

- [ ] **Další velikosti widgetu** — Lock Screen (`accessoryCircular`/`accessoryInline`), případně medium se sloupcovým grafem týdne.
- [ ] **Widget se při změně nastavení překresluje při každém kroku stepperu** (`SettingsView.onChange`) — drobnost, případně debounce.

## 🟢 Statistiky a UX

- [ ] **Další statistiky** — porovnání s předchozím týdnem/měsícem, nejhorší hodina dne, série dní pod limitem (streak).
- [ ] **Výběr jiného období** — procházení minulých týdnů/měsíců (dnes jen aktuální týden / měsíc).
- [x] **„Smazat vše" v Nastavení** — `SettingsView` má destruktivní tlačítko s `confirmationDialog`, maže přes `modelContext.delete(model: CigaretteRecord.self)` (smaže se i na ostatních zařízeních přes iCloud); snapshot widgetu se přepíše sám přes `@Query` v `ContentView`.
- [x] **Text „Naposledy před…"** — `CounterView` používá `RelativeDateTimeFormatter` (tvary řeší systém), v katalogu zbyl jediný klíč `counter.last %@`; pod minutu zůstává vlastní text.
- [ ] **Nastavení se nesynchronizuje mezi zařízeními** (limit, cena, balení) — řešitelné přes `NSUbiquitousKeyValueStore`.

## 🔵 Kvalita a budoucnost

- [ ] **Přístupnost – zbytky** — audio graf (`AXChartDescriptorRepresentable`) ve `StatsView`; bílý text na červeném tlačítku „Odebrat" má kontrast ~3,6:1 (pod 4,5:1); velikost dotykové plochy tlačítka `+` v obdélníkovém Lock Screen widgetu; ruční průchod s VoiceOver na zařízení.
- [x] **Lokalizace** — texty jsou lokalizační klíče v `Shared/Localizable.xcstrings` (cs výchozí, en přeložená); množná čísla přes plural variations. Další jazyk = přidat sloupec v katalogu.
- [ ] **Testy** — žádné. Dobré kandidáty: seskupování v `HistoryView.months`, výpočty ve `StatsView` (období, průměr, útrata), snapshot pro widget (`WidgetSnapshot`, půlnoc).
- [x] **Výkon při velkém počtu záznamů** — `CounterView`, `StatsView` a snapshot widgetu (`WidgetSnapshotSync` v `ContentView`) načítají přes `@Query` s predikátem jen dnešek / zobrazené období (+ jeden poslední záznam); den se přepočítá při návratu do popředí a o půlnoci (`NSCalendarDayChanged`). Zbývá `HistoryView`, která z principu seskupuje celou historii.

## ✅ Hotovo

- [x] **Přístupnost** (větev `qualityEnhance`) — stav vůči limitu nese i ikona a text, ne jen barva (sdílený `Shared/LimitStatus`, kontrastnější odstíny + varianta pro Zvýšený kontrast, čára limitu v grafu); VoiceOver popisky/hodnoty, oznámení po přidání/odebrání a nastavitelné číslo v počítadle; Dynamic Type (škálované číslo, tlačítka pod sebou, flexibilní pole a graf, omezený malý widget); Reduce Motion (prolnutí místo pohybu).
- [x] **Control Center ovládací prvek „+1"** — `AddCigaretteControl` (`SmokerWidget/`) volá sdílený `AddCigaretteIntent`; lze přidat i na Lock Screen / Action button.
- [x] **Rychlé „+1" bez otevření appky** — `AddCigaretteIntent` (`Shared/`) + tlačítko ve widgetu; extension zapisuje do sdíleného SwiftData store bez CloudKitu, změny do iCloudu odešle aplikace.
- [x] **Haptika** — `.sensoryFeedback` místo ručního `UIImpactFeedbackGenerator` v `CounterView`; spouští se jen z tlačítek (ne při změně z CloudKit syncu); přidání cigarety nad denní limit dává `.warning`.
- [x] **Ruční CloudKit sync** nahrazen SwiftData + CloudKit (`ModelConfiguration(cloudKitDatabase:)`); odpadly riziko přepsání dat cloudem, chybějící stránkování i `SmokeViewModel` (commit `8287362`).
- [x] **Force-unwrap `UserDefaults(suiteName:)!`** — nahrazeno `UserDefaults.smoker` s fallbackem.
- [x] **Mrtvý `resetAll()`** — odstraněn spolu s view modelem.
- [x] **Widget zobrazuje skutečný počet** dnešních cigaret vůči limitu (snapshot z App Group), ne šablonu.
- [x] **Statistiky** — souhrn (počet, průměr, krabičky, útrata) za vybrané období; měsíc = kalendářní měsíc; formátování přes `.currency` / `.number`.
- [x] **Modernizace SwiftUI** — `NavigationStack`, `Tab`, `.topBarTrailing`, `Button` místo `onTapGesture`, sloučené sheety pro přidání/úpravu času, `DateFormatter` nahrazen `Text(date, format:)`.

---

*Původně vygenerováno na základě code review 2026-08-02, přepsáno po přechodu na SwiftData 2026-11-15.*
