import SwiftUI
import WidgetKit

struct SettingsView: View {
    @AppStorage("DailyLimit", store: .smoker) private var dailyLimit = 10
    @AppStorage("IsDailyLimitEnabled", store: .smoker) private var isDailyLimitEnabled = true
    @AppStorage("PackPrice", store: .smoker) private var packPrice = 120.0
    @AppStorage("CigarettesPerPack", store: .smoker) private var cigarettesPerPack = 20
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
                Toggle(isOn: $isDailyLimitEnabled) {
                    Text("Používat denní limit")
                }
                if isDailyLimitEnabled {
                    Stepper(value: $dailyLimit, in: 1...100) {
                        HStack {
                            Text("Denní limit")
                            Spacer()
                            Text("\(dailyLimit)")
                                .monospacedDigit()
                                .foregroundColor(.accentColor)
                        }
                    }
                    .accessibilityLabel("Denní limit")
                    .accessibilityValue(cigarettesText(dailyLimit))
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
                        .accessibilityHidden(true)
                    Spacer()
                    TextField("Cena", value: $packPrice, formatter: priceFormatter)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(minWidth: 80, maxWidth: 140)
                        .focused($priceFieldFocused)
                        .accessibilityLabel("Cena za krabičku v korunách")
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
                        .accessibilityHidden(true)
                }
                Stepper(value: $cigarettesPerPack, in: 1...40) {
                    HStack {
                        Text("Cigaret v krabičce")
                        Spacer()
                        Text("\(cigarettesPerPack)")
                            .monospacedDigit()
                            .foregroundColor(.accentColor)
                    }
                }
                .accessibilityLabel("Cigaret v krabičce")
                .accessibilityValue("\(cigarettesPerPack)")
                .accessibilityIdentifier("CigarettesPerPackStepper")
                .padding(.vertical, 2)
            }
        }
        .navigationTitle("Nastavení")
        .animation(.default, value: isDailyLimitEnabled)
        .onChange(of: dailyLimit) { WidgetCenter.shared.reloadAllTimelines() }
        .onChange(of: isDailyLimitEnabled) { WidgetCenter.shared.reloadAllTimelines() }
    }
}

#Preview {
    SettingsView()
}
