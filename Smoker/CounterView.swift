import SwiftUI
import Combine

struct CounterView: View {
    @ObservedObject var viewModel: SmokeViewModel
    @State private var now: Date = Date()
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var countColor: Color {
        guard viewModel.isDailyLimitEnabled else { return .primary }
        let count = viewModel.todayCount
        let limit = viewModel.dailyLimit
        guard limit > 0 else { return .primary }
        let percent = Double(count) / Double(limit)
        switch percent {
        case ..<0.7:
            return .green
        case 0.7...1.0:
            return .orange
        default:
            return .red
        }
    }
    
    private var lastCigaretteDate: Date? {
        viewModel.records.sorted(by: { $0.date > $1.date }).first?.date
    }
    
    private var timeSinceLastCigarette: String? {
        guard let last = lastCigaretteDate else { return nil }
        let interval = now.timeIntervalSince(last)
        if interval < 60 {
            return "Naposledy před pár vteřinami"
        } else if interval < 3600 {
            let mins = Int(interval/60)
            if mins == 1 {
                return "Naposledy před minutou"
            }
            return "Naposledy před \(mins) minutami"
        } else if interval < 86400 {
            let hours = Int(interval/3600)
            if hours == 1 {
                return "Naposledy před hodinou"
            }
            return "Naposledy před \(hours) hodinami"
        } else {
            let days = Int(interval/86400)
            if days == 1 {
                return "Naposledy včera"
            }
            return "Naposledy před \(days) dny"
        }
    }
    
    // MARK: - Haptic helper
    private func triggerHaptic() {
#if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
#endif
    }

    var body: some View {
        VStack {
            Spacer()
            Text("\(viewModel.todayCount)")
                .font(.system(size: 80, weight: .bold, design: .rounded))
                .foregroundColor(countColor)
                .contentTransition(.numericText(value: Double(viewModel.todayCount)))
                .animation(.easeInOut(duration: 0.3), value: viewModel.todayCount)
            
            // NOVÉ: decentní text s časem od poslední cigarety
            if viewModel.allTimeCount > 0, let since = timeSinceLastCigarette {
                Text(since)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
                    .transition(.opacity)
            }
            
            Spacer()
            HStack(spacing: 16) {
                if viewModel.todayCount > 0 {
                    Button(action: {
                        triggerHaptic()
                        viewModel.removeLastCigarette()
                    }) {
                        HStack {
                            Image(systemName: "minus.circle.fill")
                            Text("Odebrat")
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                    }
                    .font(.system(.body, design: .rounded))
                    .buttonStyle(.glassProminent)
                    .tint(Color.red)
                    .foregroundStyle(Color.white)
                    .transition(.scale.combined(with: .opacity))
                }
                
                Button(action: {
                    triggerHaptic()
                    viewModel.addCigarette()
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Přidat")
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                }
                .font(.system(.body, design: .rounded))
                .fontWeight(.bold)
                .buttonStyle(.glassProminent)
                .foregroundStyle(Color.white)
            }
            .padding()
            .animation(
                .spring(response: 0.4, dampingFraction: 0.5, blendDuration: 0.3),
                value: viewModel.todayCount
            )
        }
        .onReceive(timer) { value in
            now = value
        }
    }
}

#Preview {
    CounterView(viewModel: SmokeViewModel())
}
