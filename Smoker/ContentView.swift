import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Query private var records: [CigaretteRecord]

    var body: some View {
        TabView {
            Tab("tab.counter", systemImage: "plus.circle") {
                NavigationStack {
                    CounterView()
                        .navigationTitle("tab.counter")
                }
            }
            Tab("tab.stats", systemImage: "chart.bar.xaxis") {
                NavigationStack {
                    StatsView()
                }
            }
            Tab("tab.history", systemImage: "clock.arrow.circlepath") {
                NavigationStack {
                    HistoryView()
                }
            }
            Tab("tab.settings", systemImage: "gear") {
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
