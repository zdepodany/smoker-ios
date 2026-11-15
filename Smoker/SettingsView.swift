import SwiftData
import SwiftUI
import WidgetKit

struct SettingsView: View {
    @AppStorage("DailyLimit", store: .smoker) private var dailyLimit = 10
    @AppStorage("IsDailyLimitEnabled", store: .smoker) private var isDailyLimitEnabled = true
    @AppStorage("PackPrice", store: .smoker) private var packPrice = 120.0
    @AppStorage("CigarettesPerPack", store: .smoker) private var cigarettesPerPack = 20
    @FocusState private var priceFieldFocused: Bool
    @Environment(\.modelContext) private var modelContext
    @State private var isConfirmingDeleteAll = false
    @State private var isShowingDeleteError = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Při Reduce Motion se řádky jen prolnou, neposouvají se.
    private var rowTransition: AnyTransition {
        reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity)
    }

    // Pomocný formatter pro cenu (formát čísla podle jazyka zařízení)
    private var priceFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        formatter.locale = .autoupdatingCurrent
        return formatter
    }
    
    var body: some View {
        Form {
            Section(header: Text("settings.limit.section")) {
                Toggle(isOn: $isDailyLimitEnabled) {
                    Text("settings.limit.toggle")
                }
                if isDailyLimitEnabled {
                    Stepper(value: $dailyLimit, in: 1...100) {
                        HStack {
                            Text("settings.limit.title")
                            Spacer()
                            Text("\(dailyLimit)")
                                .monospacedDigit()
                                .foregroundColor(.accentColor)
                        }
                    }
                    .accessibilityLabel("settings.limit.title")
                    .accessibilityValue(cigarettesText(dailyLimit))
                    .transition(rowTransition)
                    
                    Text("settings.limit.footer")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .transition(rowTransition)
                }
            }
            
            Section(header: Text("settings.pack.section")) {
                HStack {
                    Text("settings.pack.price")
                        .accessibilityHidden(true)
                    Spacer()
                    TextField("settings.pack.price.placeholder", value: $packPrice, formatter: priceFormatter)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(minWidth: 80, maxWidth: 140)
                        .focused($priceFieldFocused)
                        .accessibilityLabel("settings.pack.price.accessibility")
                    Text("settings.pack.currency")
                        .foregroundColor(.secondary)
                        .accessibilityHidden(true)
                }
                Stepper(value: $cigarettesPerPack, in: 1...40) {
                    HStack {
                        Text("settings.pack.size")
                        Spacer()
                        Text("\(cigarettesPerPack)")
                            .monospacedDigit()
                            .foregroundColor(.accentColor)
                    }
                }
                .accessibilityLabel("settings.pack.size")
                .accessibilityValue("\(cigarettesPerPack)")
                .accessibilityIdentifier("CigarettesPerPackStepper")
                .padding(.vertical, 2)
            }

            Section(footer: Text("settings.deleteAll.footer")) {
                Button("settings.deleteAll.button", role: .destructive) {
                    isConfirmingDeleteAll = true
                }
                .accessibilityIdentifier("DeleteAllButton")
                .alert("settings.deleteAll.title", isPresented: $isConfirmingDeleteAll) {
                    Button("common.cancel", role: .cancel) {}
                    Button("settings.deleteAll.confirm", role: .destructive) {
                        // Snapshot widgetu se přepíše v ContentView po změně záznamů.
                        do {
                            try modelContext.delete(model: CigaretteRecord.self)
                        } catch {
                            isShowingDeleteError = true
                        }
                    }
                } message: {
                    Text("settings.deleteAll.message")
                }
            }
        }
        .alert("settings.deleteAll.error.title", isPresented: $isShowingDeleteError) {
            Button("common.ok", role: .cancel) {}
        } message: {
            Text("settings.deleteAll.error.message")
        }
        .navigationTitle("tab.settings")
        // Klávesnice jde zavřít tažením seznamu i tlačítkem „Hotovo“ v liště (decimalPad nemá Return;
        // toolbar nad klávesnicí se v TabView + NavigationStack nespolehlivě zobrazuje).
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            if priceFieldFocused {
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.done") {
                        priceFieldFocused = false
                    }
                    .accessibilityIdentifier("DoneButton")
                }
            }
        }
        .animation(.default, value: isDailyLimitEnabled)
        .onChange(of: dailyLimit) { WidgetCenter.shared.reloadAllTimelines() }
        .onChange(of: isDailyLimitEnabled) { WidgetCenter.shared.reloadAllTimelines() }
    }
}

#Preview {
    SettingsView()
}
