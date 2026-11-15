import AppIntents
import SwiftData
import WidgetKit

/// Přidá jednu cigaretu bez otevření aplikace (tlačítko ve widgetu, Control Center, Action button, Siri).
struct AddCigaretteIntent: AppIntent {
    static let title: LocalizedStringResource = "Přidat cigaretu"
    static let description = IntentDescription("Zapíše jednu cigaretu s aktuálním časem.")
    static let openAppWhenRun = false

    /// Container se drží po celou dobu běhu procesu – `ModelContext` ho sám neudrží naživu.
    @MainActor private static var container: ModelContainer?

    @MainActor
    func perform() async throws -> some IntentResult {
        let container = try Self.container ?? SharedModelContainer.make(cloudKit: false)
        Self.container = container

        let context = container.mainContext
        context.insert(CigaretteRecord(date: .now))
        try context.save()

        // Widget nečte SwiftData, jen snapshot – přepočítáme dnešní počet z uloženého stavu.
        let startOfDay = Calendar.current.startOfDay(for: .now)
        let count = try context.fetchCount(FetchDescriptor<CigaretteRecord>(predicate: #Predicate { $0.date >= startOfDay }))
        WidgetSnapshot.write(todayCount: count)
        return .result()
    }
}
