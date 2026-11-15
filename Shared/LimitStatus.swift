import SwiftUI
import UIKit

/// Stav dnešního počtu cigaret vůči dennímu limitu. Jediné místo, kde se rozhoduje o barvě, ikoně a popisku –
/// stav se tak nikdy nenese jen barvou (přístupnost) a app, graf i widget zůstávají konzistentní.
enum LimitStatus {
    /// Do 70 % limitu.
    case ok
    /// Od 70 % limitu až po limit včetně.
    case near
    /// Nad limitem.
    case over

    /// `nil`, pokud je limit vypnutý nebo nulový – pak se žádný stav nezobrazuje.
    init?(count: Int, limit: Int, isEnabled: Bool) {
        guard isEnabled, limit > 0 else { return nil }
        if count > limit {
            self = .over
        } else if Double(count) / Double(limit) >= 0.7 {
            self = .near
        } else {
            self = .ok
        }
    }

    /// V light módu tmavší odstíny, aby velké číslo splnilo kontrast 3:1 (u systémové oranžové na bílé je jen ~2:1);
    /// v dark módu systémové barvy. Při zapnutém Zvýšeném kontrastu ještě tmavší (light) resp. systémové varianty (dark).
    var color: Color {
        switch self {
        case .ok:
            Color(Self.dynamic(
                light: UIColor(red: 0.12, green: 0.55, blue: 0.22, alpha: 1),
                lightHighContrast: UIColor(red: 0.00, green: 0.40, blue: 0.12, alpha: 1),
                dark: .systemGreen))
        case .near:
            Color(Self.dynamic(
                light: UIColor(red: 0.70, green: 0.36, blue: 0.00, alpha: 1),
                lightHighContrast: UIColor(red: 0.55, green: 0.26, blue: 0.00, alpha: 1),
                dark: .systemOrange))
        case .over:
            Color(Self.dynamic(
                light: UIColor(red: 0.84, green: 0.00, blue: 0.08, alpha: 1),
                lightHighContrast: UIColor(red: 0.65, green: 0.00, blue: 0.05, alpha: 1),
                dark: .systemRed))
        }
    }

    var symbolName: String {
        switch self {
        case .ok: "checkmark.circle.fill"
        case .near: "exclamationmark.circle.fill"
        case .over: "exclamationmark.triangle.fill"
        }
    }

    /// Slovní popis stavu pro VoiceOver.
    var spokenDescription: String {
        switch self {
        case .ok: String(localized: "limit.status.ok")
        case .near: String(localized: "limit.status.near")
        case .over: String(localized: "limit.status.over")
        }
    }

    private static func dynamic(light: UIColor, lightHighContrast: UIColor, dark: UIColor) -> UIColor {
        UIColor { traits in
            if traits.userInterfaceStyle == .dark { return dark }
            return traits.accessibilityContrast == .high ? lightHighContrast : light
        }
    }
}

/// Počet cigaret se správným množným číslem pro jazyk zařízení (tvary řeší plural variations v katalogu).
func cigarettesText(_ count: Int) -> String {
    String(localized: "cigarettes.count \(count)")
}
