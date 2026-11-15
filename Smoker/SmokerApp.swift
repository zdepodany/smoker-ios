// Tento soubor smí být pouze v hlavní aplikaci – NE v widget targetu!
import SwiftUI
import SwiftData

@main
struct SmokerApp: App {
    /// Úložiště v App Group kontejneru, automaticky synchronizované přes iCloud (CloudKit).
    private let container: ModelContainer = {
        do {
            return try SharedModelContainer.make()
        } catch {
            fatalError("Nepodařilo se vytvořit ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}
