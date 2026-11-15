// Tento soubor smí být pouze ve widget extension – NE v hlavní aplikaci!
import WidgetKit
import SwiftUI

@main
struct SmokerWidgetBundle: WidgetBundle {
    var body: some Widget {
        SmokerWidget()
        AddCigaretteControl()
    }
}
