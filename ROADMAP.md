# ROADMAP.md

Přehled možných vylepšení appky Smoker. Neřazeno závazně, spíš podle toho, co má asi největší dopad.

## 🔴 Datová vrstva / spolehlivost

- [ ] **CloudKit sync po jednom záznamu** — každá cigareta = samostatný save/update/delete request. Bez řešení chyb a konfliktů. `fetchFromCloud()` při syncu prostě přepíše lokální data cloudem ("cloud vždy vyhrává"). Riziko rozjetých dat mezi zařízeními při výpadku sítě nebo rychlém tapání.
  → Přejít na dávkové `CKModifyRecordsOperation`, promyslet merge (např. last-write-wins podle timestampu).
- [ ] **Force-unwrap `UserDefaults(suiteName:)!`** — pokud by chyběl/špatně fungoval App Group entitlement, appka spadne hned při startu bez srozumitelné chyby.
- [ ] **`aps-environment` = `development`** v `Smoker.entitlements` — před App Store buildem přepnout na `production`.

## 🟡 Mrtvý / nedokončený kód

- [ ] **`resetAll()`** ve view modelu nikde v UI není zavolané. Buď dodělat tlačítko "Smazat vše" v Nastavení, nebo kód smazat.
- [ ] **Widget je pořád jen Xcode šablona:**
  - `SmokerWidget` zobrazuje placeholder emoji/čas, ne skutečný počet cigaret.
  - `SmokerWidgetControl` je pořád nesmyslný "Start Timer" toggle ze šablony.
  - → Největší nevyužitý potenciál appky. Widget na ploše s dnešním počtem + rychlé "+1" tlačítko (Lock Screen / Control Center) sedí přesně do zaměření appky.

## 🟢 UX drobnosti

- [ ] Chybí potvrzovací dialog u destruktivních akcí — hlavně pokud přibude "Smazat vše".
- [ ] `StatsView` v měsíčním pohledu bere posledních 30 dní místo skutečného kalendářního měsíce — může být matoucí.
- [ ] Accessibility je zatím jen `accessibilityIdentifier` pro testy, ne pro VoiceOver. Appka co se tváří jako nativní Apple produkt by měla mít pořádnou podporu VoiceOver a Dynamic Type.

## 🔵 Do budoucna (pokud směřuje na App Store)

- [ ] Texty natvrdo v češtině v kódu, ne přes `Localizable.xcstrings` — pro víc jazyků by to chtělo přepsat na lokalizační klíče.
- [ ] Žádné testy — hlavně `SmokeViewModel`, grouping v `HistoryView`, výpočty ve `StatsView`. Čistě lokální/CloudKit logika bez UI závislostí, takže by šly napsat docela snadno.

---

*Vygenerováno na základě code review 2026-08-02. Aktualizuj/škrtej položky podle toho, jak se do nich pustíme.*
