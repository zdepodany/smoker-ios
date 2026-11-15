// Tento soubor smí být pouze ve widget extension – NE v hlavní aplikaci!
import WidgetKit
import SwiftUI
import AppIntents

/// Ovládací prvek do Control Center (a na Lock Screen / Action button): zapíše jednu cigaretu.
struct AddCigaretteControl: ControlWidget {
    static let kind = "cz.zdenda.Smoker.AddCigaretteControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: AddCigaretteIntent()) {
                Label("Přidat cigaretu", image: "custom.cigarette")
            }
        }
        .displayName("Přidat cigaretu")
        .description("Zapíše jednu cigaretu s aktuálním časem.")
    }
}
