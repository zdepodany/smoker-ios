import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: SmokeViewModel
    @State private var showSyncErrorAlert = false

    var body: some View {
        Form {
            Section(header: Text("Denní limit")) {
                Toggle(isOn: $viewModel.isDailyLimitEnabled) {
                    Text("Používat denní limit")
                }
                if viewModel.isDailyLimitEnabled {
                    Stepper(value: $viewModel.dailyLimit, in: 1...100) {
                        HStack {
                            Text("Denní limit")
                            Spacer()
                            Text("\(viewModel.dailyLimit)")
                                .monospacedDigit()
                                .foregroundColor(.accentColor)
                        }
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    
                    Text("Zadejte maximální počet cigaret na den. Aplikace vás upozorní, pokud se limitu blížíte.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }

            Section {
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
            }
        }
        .navigationTitle("Nastavení")
        .animation(.default, value: viewModel.isDailyLimitEnabled)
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
