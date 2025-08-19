import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: SmokeViewModel
    @State private var showSyncErrorAlert = false
    @FocusState private var priceFieldFocused: Bool

    // Pomocný formatter pro cenu (Kč)
    private var priceFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        formatter.locale = Locale(identifier: "cs_CZ")
        return formatter
    }
    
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
            
            Section(header: Text("Cena a balení")) {
                HStack {
                    Text("Cena za krabičku")
                    Spacer()
                    TextField("Cena", value: $viewModel.packPrice, formatter: priceFormatter)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                        .focused($priceFieldFocused)
                        .toolbar {
                            // Zobrazíme pouze pokud je pole aktivní
                            if priceFieldFocused {
                                ToolbarItemGroup(placement: .keyboard) {
                                    Spacer()
                                    Button("Hotovo") {
                                        priceFieldFocused = false
                                    }
                                    .accessibilityIdentifier("DoneButton")
                                }
                            }
                        }
                    Text("Kč")
                        .foregroundColor(.secondary)
                }
                Stepper(value: $viewModel.cigarettesPerPack, in: 1...40) {
                    HStack {
                        Text("Cigaret v krabičce")
                        Spacer()
                        Text("\(viewModel.cigarettesPerPack)")
                            .monospacedDigit()
                            .foregroundColor(.accentColor)
                    }
                }
                .accessibilityIdentifier("CigarettesPerPackStepper")
                .padding(.vertical, 2)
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
