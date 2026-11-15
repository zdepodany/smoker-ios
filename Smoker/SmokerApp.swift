// Tento soubor smí být pouze v hlavní aplikaci – NE v widget targetu!
import SwiftUI
import SwiftData

@main
struct SmokerApp: App {
    /// Úložiště v App Group kontejneru, automaticky synchronizované přes iCloud (CloudKit).
    private let container: ModelContainer = {
        let configuration = ModelConfiguration(
            schema: Schema([CigaretteRecord.self]),
            groupContainer: .identifier(AppGroup.identifier),
            cloudKitDatabase: .private("iCloud.Smoker")
        )
        do {
            return try ModelContainer(for: CigaretteRecord.self, configurations: configuration)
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
