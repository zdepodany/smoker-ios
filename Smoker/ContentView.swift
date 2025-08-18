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
                HistoryView(viewModel: viewModel)
            }
            .tabItem {
                Label("Historie", systemImage: "clock.arrow.circlepath")
            }
            .tag(1)
            
            NavigationView {
                SettingsView(viewModel: viewModel)
            }
            .tabItem {
                Label("Nastavení", systemImage: "gear")
            }
            .tag(2)
        }
    }
}

#Preview {
    ContentView()
}
