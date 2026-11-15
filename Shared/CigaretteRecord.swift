import Foundation
import SwiftData

/// Jediný model aplikace. Výchozí hodnoty a žádné `unique` atributy jsou vyžadované pro synchronizaci přes CloudKit.
@Model
final class CigaretteRecord {
    var date: Date = Date.now

    init(date: Date = .now) {
        self.date = date
    }
}
