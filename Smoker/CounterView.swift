import SwiftUI
import SwiftData
import Combine

struct CounterView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CigaretteRecord.date, order: .reverse) private var records: [CigaretteRecord]
    @AppStorage("DailyLimit", store: .smoker) private var dailyLimit = 10
    @AppStorage("IsDailyLimitEnabled", store: .smoker) private var isDailyLimitEnabled = true
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Velké číslo se škáluje s Dynamic Type (a podle .minimumScaleFactor se vejde i na největších velikostech).
    @ScaledMetric(relativeTo: .largeTitle) private var countFontSize: CGFloat = 80
    @State private var now: Date = Date()
    @State private var addFeedback = 0
    @State private var removeFeedback = 0
    @State private var limitExceededFeedback = 0
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var todayCount: Int {
        records.filter { Calendar.current.isDateInToday($0.date) }.count
    }

    private var status: LimitStatus? {
        LimitStatus(count: todayCount, limit: dailyLimit, isEnabled: isDailyLimitEnabled)
    }

    private var countColor: Color {
        status?.color ?? .primary
    }

    /// Hodnota pro VoiceOver, např. „7 z 10, blízko limitu“.
    private func countAccessibilityValue(for count: Int) -> String {
        guard let status = LimitStatus(count: count, limit: dailyLimit, isEnabled: isDailyLimitEnabled) else {
            return cigarettesText(count)
        }
        return "\(count) z \(dailyLimit), \(status.spokenDescription)"
    }

    private func addCigarette() {
        let willExceed = isDailyLimitEnabled && dailyLimit > 0 && todayCount + 1 > dailyLimit
        if willExceed {
            limitExceededFeedback += 1
        } else {
            addFeedback += 1
        }
        modelContext.insert(CigaretteRecord())
        announce("Přidáno. \(countAccessibilityValue(for: todayCount + 1))")
    }

    private func removeLastCigarette() {
        guard let last = records.first, todayCount > 0 else { return }
        removeFeedback += 1
        modelContext.delete(last)
        announce("Odebráno. \(countAccessibilityValue(for: todayCount - 1))")
    }

    /// VoiceOver jinak změnu čísla neoznámí, protože focus zůstává na tlačítku.
    private func announce(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }

    private var lastCigaretteDate: Date? {
        records.first?.date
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
    
    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: 4) {
                Text("\(todayCount)")
                    .font(.system(size: countFontSize, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .foregroundColor(countColor)
                    // Při Reduce Motion se číslice nerolují, jen prolnou.
                    .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(todayCount)))
                    .animation(.easeInOut(duration: 0.3), value: todayCount)

                // Stav vůči limitu nesený i textem a ikonou, ne jen barvou.
                if let status {
                    Label("z \(dailyLimit) dnes", systemImage: status.symbolName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(status.color)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Dnes vykouřeno")
            .accessibilityValue(countAccessibilityValue(for: todayCount))
            // Přejetí nahoru/dolů na čísle přidá/odebere cigaretu.
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: addCigarette()
                case .decrement: removeLastCigarette()
                @unknown default: break
                }
            }

            // NOVÉ: decentní text s časem od poslední cigarety
            if !records.isEmpty, let since = timeSinceLastCigarette {
                Text(since)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
                    .transition(.opacity)
            }
            
            Spacer()
            // Na větších velikostech písma se tlačítka řadí pod sebe, aby se jejich popisky nelámaly.
            let buttonLayout = dynamicTypeSize >= .xxxLarge
                ? AnyLayout(VStackLayout(spacing: 12))
                : AnyLayout(HStackLayout(spacing: 16))
            buttonLayout {
                if todayCount > 0 {
                    Button(action: removeLastCigarette) {
                        HStack {
                            Image(systemName: "minus.circle.fill")
                                .accessibilityHidden(true)
                            Text("Odebrat")
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                    }
                    .font(.system(.body, design: .rounded))
                    .buttonStyle(.glassProminent)
                    .tint(Color.red)
                    .foregroundStyle(Color.white)
                    .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
                    .accessibilityHint("Odebere poslední zaznamenanou cigaretu")
                }
                
                Button(action: addCigarette) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .accessibilityHidden(true)
                        Text("Přidat")
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                }
                .font(.system(.body, design: .rounded))
                .fontWeight(.bold)
                .buttonStyle(.glassProminent)
                .foregroundStyle(Color.white)
                .accessibilityHint("Zapíše cigaretu s aktuálním časem")
            }
            .padding()
            .animation(
                reduceMotion
                    ? .easeInOut(duration: 0.2)
                    : .spring(response: 0.4, dampingFraction: 0.5, blendDuration: 0.3),
                value: todayCount
            )
        }
        .sensoryFeedback(.impact(weight: .light), trigger: addFeedback)
        .sensoryFeedback(.impact(weight: .light), trigger: removeFeedback)
        .sensoryFeedback(.warning, trigger: limitExceededFeedback)
        .onReceive(timer) { value in
            now = value
        }
    }
}

#Preview {
    CounterView()
        .modelContainer(for: CigaretteRecord.self, inMemory: true)
}
