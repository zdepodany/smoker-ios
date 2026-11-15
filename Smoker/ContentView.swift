import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    /// Začátek aktuálního dne – z něj si pohledy skládají predikáty, aby nenačítaly celou historii.
    @State private var today = Calendar.current.startOfDay(for: .now)

    var body: some View {
        TabView {
            Tab("tab.counter", systemImage: "plus.circle") {
                NavigationStack {
                    CounterView(today: today)
                        .navigationTitle("tab.counter")
                }
            }
            Tab("tab.stats", systemImage: "chart.bar.xaxis") {
                NavigationStack {
                    StatsView(today: today)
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
        .background { WidgetSnapshotSync(today: today) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshToday() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            refreshToday()
        }
    }

    private func refreshToday() {
        let start = Calendar.current.startOfDay(for: .now)
        if start != today { today = start }
    }
}

/// Načítá jen dnešní záznamy a zapisuje z nich snapshot pro widget.
private struct WidgetSnapshotSync: View {
    @Environment(\.scenePhase) private var scenePhase
    @Query private var records: [CigaretteRecord]

    init(today: Date) {
        let end = Calendar.current.date(byAdding: .day, value: 1, to: today) ?? today
        _records = Query(filter: #Predicate<CigaretteRecord> { $0.date >= today && $0.date < end })
    }

    var body: some View {
        Color.clear
            .onChange(of: records.count, initial: true) {
                WidgetSnapshot.write(todayCount: records.count)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { WidgetSnapshot.write(todayCount: records.count) }
            }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: CigaretteRecord.self, inMemory: true)
}
