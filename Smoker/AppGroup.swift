import Foundation
import WidgetKit

/// Sdílený App Group kontejner mezi aplikací a widgetem.
enum AppGroup {
    static let identifier = "group.com.zdepodany.smoker"
}

extension UserDefaults {
    /// Sdílené nastavení (denní limit, cena…). Při nedostupném App Group spadne na standardní úložiště místo pádu.
    static let smoker = UserDefaults(suiteName: AppGroup.identifier) ?? .standard
}

/// Zapíše widgetu snapshot dnešního počtu cigaret a vyžádá si jeho překreslení.
enum WidgetSnapshot {
    static func update(with records: [CigaretteRecord]) {
        let calendar = Calendar.current
        let defaults = UserDefaults.smoker
        defaults.set(records.filter { calendar.isDateInToday($0.date) }.count, forKey: "TodayCount")
        defaults.set(calendar.startOfDay(for: .now), forKey: "TodayCountDay")
        WidgetCenter.shared.reloadAllTimelines()
    }
}
