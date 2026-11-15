import SwiftUI
import SwiftData
import Combine

struct CounterView: View {
    @Environment(\.modelContext) private var modelContext
    /// Jen dnešní záznamy a jediný poslední záznam – ne celá historie.
    @Query private var todayRecords: [CigaretteRecord]
    @Query private var lastRecords: [CigaretteRecord]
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

    init(today: Date) {
        let end = Calendar.current.date(byAdding: .day, value: 1, to: today) ?? today
        _todayRecords = Query(filter: #Predicate<CigaretteRecord> { $0.date >= today && $0.date < end })
        var last = FetchDescriptor<CigaretteRecord>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        last.fetchLimit = 1
        _lastRecords = Query(last)
    }

    private var todayCount: Int { todayRecords.count }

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
        return String(localized: "counter.accessibility.value \(count) \(dailyLimit) \(status.spokenDescription)")
    }

    private func addCigarette() {
        let willExceed = isDailyLimitEnabled && dailyLimit > 0 && todayCount + 1 > dailyLimit
        if willExceed {
            limitExceededFeedback += 1
        } else {
            addFeedback += 1
        }
        modelContext.insert(CigaretteRecord())
        announce(String(localized: "counter.announce.added \(countAccessibilityValue(for: todayCount + 1))"))
    }

    private func removeLastCigarette() {
        guard let last = lastRecords.first, todayCount > 0 else { return }
        removeFeedback += 1
        modelContext.delete(last)
        announce(String(localized: "counter.announce.removed \(countAccessibilityValue(for: todayCount - 1))"))
    }

    /// VoiceOver jinak změnu čísla neoznámí, protože focus zůstává na tlačítku.
    private func announce(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }

    private var lastCigaretteDate: Date? {
        lastRecords.first?.date
    }
    
    private var timeSinceLastCigarette: String? {
        guard let last = lastCigaretteDate else { return nil }
        let interval = now.timeIntervalSince(last)
        // Množná čísla řeší katalog (plural variations), ne kód.
        if interval < 60 {
            return String(localized: "counter.last.seconds")
        } else if interval < 3600 {
            return String(localized: "counter.last.minutes \(Int(interval / 60))")
        } else if interval < 86400 {
            return String(localized: "counter.last.hours \(Int(interval / 3600))")
        } else {
            return String(localized: "counter.last.days \(Int(interval / 86400))")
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
                    Label("counter.ofLimitToday \(dailyLimit)", systemImage: status.symbolName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(status.color)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("counter.accessibility.label")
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
            if let since = timeSinceLastCigarette {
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
                            Text("counter.remove")
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                    }
                    .font(.system(.body, design: .rounded))
                    .buttonStyle(.glassProminent)
                    .tint(Color.red)
                    .foregroundStyle(Color.white)
                    .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
                    .accessibilityHint("counter.remove.hint")
                }
                
                Button(action: addCigarette) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .accessibilityHidden(true)
                        Text("counter.add")
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                }
                .font(.system(.body, design: .rounded))
                .fontWeight(.bold)
                .buttonStyle(.glassProminent)
                .foregroundStyle(Color.white)
                .accessibilityHint("counter.add.hint")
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
    CounterView(today: .now)
        .modelContainer(for: CigaretteRecord.self, inMemory: true)
}
