import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: SmokeViewModel
    @State private var showResetAlert = false
    @State private var showSyncErrorAlert = false
    
    var body: some View {
        Form {
            Section {
                Button(role: .destructive) {
                    showResetAlert = true
                } label: {
                    Text("Vymazat vše")
                }
                Button {
                    viewModel.syncWithCloud()
                } label: {
                    if viewModel.isSyncing {
                        HStack {
                            ProgressView()
                            Text("Synchronizuji…")
                        }
                    } else if viewModel.syncSuccess == true {
                        Label("Synchronizováno", systemImage: "checkmark.circle")
                            .foregroundColor(.accentColor)
                    } else if viewModel.syncSuccess == false {
                        Label("Chyba synchronizace", systemImage: "exclamationmark.triangle")
                            .foregroundColor(.red)
                    } else {
                        Label("Synchronizovat s iCloudem", systemImage: "arrow.clockwise.circle")
                    }
                }
                .disabled(viewModel.isSyncing)
            } footer: {
                Text("Tato akce smaže veškerou historii.")
            }
        }
        .navigationTitle("Nastavení")
        .alert("Opravdu chcete smazat všechna data?", isPresented: $showResetAlert) {
            Button("Zrušit", role: .cancel) {}
            Button("Smazat vše", role: .destructive) {
                viewModel.resetAll()
            }
        }
        .onChange(of: viewModel.syncErrorMessage) { _, newValue in
            showSyncErrorAlert = newValue != nil
        }
        .alert("Chyba synchronizace", isPresented: $showSyncErrorAlert, presenting: viewModel.syncErrorMessage) { _ in
            Button("OK", role: .cancel) {}
        } message: { errorMsg in
            Text(errorMsg)
        }
    }
}

#Preview {
    SettingsView(viewModel: SmokeViewModel())
}
