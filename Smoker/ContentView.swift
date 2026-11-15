import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Query private var records: [CigaretteRecord]

    var body: some View {
        TabView {
            Tab("Počítadlo", systemImage: "plus.circle") {
                NavigationStack {
                    CounterView()
                        .navigationTitle("Počítadlo")
                }
            }
            Tab("Statistiky", systemImage: "chart.bar.xaxis") {
                NavigationStack {
                    StatsView()
                }
            }
            Tab("Historie", systemImage: "clock.arrow.circlepath") {
                NavigationStack {
                    HistoryView()
                }
            }
            Tab("Nastavení", systemImage: "gear") {
                NavigationStack {
                    SettingsView()
                }
            }
        }
        // Jediné místo, které drží widget aktuální – reaguje na změny lokálně i z iCloudu.
        .onChange(of: records.map(\.date), initial: true) {
            WidgetSnapshot.update(with: records)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { WidgetSnapshot.update(with: records) }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: CigaretteRecord.self, inMemory: true)
}
