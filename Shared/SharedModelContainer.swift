import SwiftData

/// Jediné místo, které vytváří úložiště pro aplikaci i pro intent běžící ve widget extension.
enum SharedModelContainer {
    /// - Parameter cloudKit: Aplikace synchronizuje přes CloudKit. Widget extension ho nespouští (je to pro ni příliš těžké
    ///   a nemá iCloud entitlement) – zapisuje jen do sdíleného store a změny do iCloudu odešle aplikace.
    static func make(cloudKit: Bool = true) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: Schema([CigaretteRecord.self]),
            groupContainer: .identifier(AppGroup.identifier),
            cloudKitDatabase: cloudKit ? .private("iCloud.Smoker") : .none
        )
        return try ModelContainer(for: CigaretteRecord.self, configurations: configuration)
    }
}
