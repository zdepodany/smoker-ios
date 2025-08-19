import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = SmokeViewModel()
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationView {
                CounterView(viewModel: viewModel)
                    .navigationTitle("Počítadlo")
            }
            .tabItem {
                Label("Počítadlo", systemImage: "plus.circle")
            }
            .tag(0)
            
            NavigationView {
                StatsView(viewModel: viewModel)
            }
            .tabItem {
                Label("Statistiky", systemImage: "chart.bar.xaxis")
            }
            .tag(1)
            
            NavigationView {
                HistoryView(viewModel: viewModel)
            }
            .tabItem {
                Label("Historie", systemImage: "clock.arrow.circlepath")
            }
            .tag(2)
            
            NavigationView {
                SettingsView(viewModel: viewModel)
            }
            .tabItem {
                Label("Nastavení", systemImage: "gear")
            }
            .tag(3)
        }
    }
}

#Preview {
    ContentView()
}
