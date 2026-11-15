import SwiftUI
import SwiftData
import Combine

struct CounterView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CigaretteRecord.date, order: .reverse) private var records: [CigaretteRecord]
    @AppStorage("DailyLimit", store: .smoker) private var dailyLimit = 10
    @AppStorage("IsDailyLimitEnabled", store: .smoker) private var isDailyLimitEnabled = true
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
    private var countAccessibilityValue: String {
        guard let status else { return cigarettesText(todayCount) }
        return "\(todayCount) z \(dailyLimit), \(status.spokenDescription)"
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
                    .font(.system(size: 80, weight: .bold, design: .rounded))
                    .foregroundColor(countColor)
                    .contentTransition(.numericText(value: Double(todayCount)))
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
            .accessibilityValue(countAccessibilityValue)

            // NOVÉ: decentní text s časem od poslední cigarety
            if !records.isEmpty, let since = timeSinceLastCigarette {
                Text(since)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
                    .transition(.opacity)
            }
            
            Spacer()
            HStack(spacing: 16) {
                if todayCount > 0 {
                    Button(action: {
                        removeFeedback += 1
                        if let last = records.first { modelContext.delete(last) }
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
                    if isDailyLimitEnabled && dailyLimit > 0 && todayCount + 1 > dailyLimit {
                        limitExceededFeedback += 1
                    } else {
                        addFeedback += 1
                    }
                    modelContext.insert(CigaretteRecord())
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
