// Tento soubor smí být pouze ve widget extension – NE v hlavní aplikaci!
import WidgetKit
import SwiftUI
import AppIntents

struct SmokerEntry: TimelineEntry {
    let date: Date
    let todayCount: Int
    let dailyLimit: Int
    let isLimitEnabled: Bool
}

/// Čte snapshot dnešního počtu a nastavení ze sdíleného App Group kontejneru (zapisuje je aplikace, viz `WidgetSnapshot`).
struct Provider: TimelineProvider {
    private static let suiteName = "group.com.zdepodany.smoker"

    func placeholder(in context: Context) -> SmokerEntry {
        SmokerEntry(date: Date(), todayCount: 3, dailyLimit: 10, isLimitEnabled: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (SmokerEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SmokerEntry>) -> Void) {
        // Aktualizace o půlnoci, kdy se denní počet vynuluje; mezitím reloadne widget aplikace.
        let midnight = Calendar.current.nextDate(
            after: Date(),
            matching: DateComponents(hour: 0, minute: 0),
            matchingPolicy: .nextTime
        ) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [currentEntry()], policy: .after(midnight)))
    }

    private func currentEntry() -> SmokerEntry {
        let defaults = UserDefaults(suiteName: Self.suiteName)
        // Snapshot zapisuje aplikace; po půlnoci (jiný den než ve snapshotu) je dnešní počet 0.
        let snapshotDay = defaults?.object(forKey: "TodayCountDay") as? Date
        let isFresh = snapshotDay.map { Calendar.current.isDateInToday($0) } ?? false
        return SmokerEntry(
            date: Date(),
            todayCount: isFresh ? defaults?.integer(forKey: "TodayCount") ?? 0 : 0,
            dailyLimit: defaults?.object(forKey: "DailyLimit") as? Int ?? 10,
            isLimitEnabled: defaults?.object(forKey: "IsDailyLimitEnabled") as? Bool ?? true
        )
    }
}

struct SmokerWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: SmokerEntry

    private var hasLimit: Bool { entry.isLimitEnabled && entry.dailyLimit > 0 }

    private var countColor: Color {
        guard entry.isLimitEnabled, entry.dailyLimit > 0 else { return .primary }
        switch Double(entry.todayCount) / Double(entry.dailyLimit) {
        case ..<0.7: return .green
        case 0.7...1.0: return .orange
        default: return .red
        }
    }

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        default: small
        }
    }

    private var circular: some View {
        Group {
            if hasLimit {
                Gauge(value: Double(min(entry.todayCount, entry.dailyLimit)), in: 0...Double(entry.dailyLimit)) {
                    Image("custom.cigarette")
                } currentValueLabel: {
                    Text("\(entry.todayCount)")
                }
                .gaugeStyle(.accessoryCircular)
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    Text("\(entry.todayCount)").font(.title.bold())
                }
            }
        }
    }

    private var rectangular: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("Dnes").font(.caption).foregroundStyle(.secondary)
                // Počet velký, limit menší vedle něj – jinak se dlouhý text ořezává.
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(entry.todayCount)")
                        .font(.title.bold())
                        .contentTransition(.numericText())
                    if hasLimit {
                        Text("z \(entry.dailyLimit)")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            Button(intent: AddCigaretteIntent()) {
                Image(systemName: "plus")
            }
        }
    }

    private var inline: some View {
        Text(hasLimit ? "Dnes \(entry.todayCount) z \(entry.dailyLimit)" : "Dnes \(entry.todayCount)")
    }

    private var small: some View {
        VStack(spacing: 2) {
            Text("Dnes")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(entry.todayCount)")
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundStyle(countColor)
                .contentTransition(.numericText())
            if entry.isLimitEnabled {
                Text("z \(entry.dailyLimit)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button(intent: AddCigaretteIntent()) {
                Image(systemName: "plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(countColor)
            .padding(.top, 4)
        }
    }
}

struct SmokerWidget: Widget {
    let kind: String = "SmokerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            SmokerWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Dnešní cigarety")
        .description("Počet dnes vykouřených cigaret vůči dennímu limitu.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

#Preview("Lock Screen", as: .accessoryCircular) {
    SmokerWidget()
} timeline: {
    SmokerEntry(date: .now, todayCount: 6, dailyLimit: 10, isLimitEnabled: true)
}

#Preview("Lock Screen – obdélník", as: .accessoryRectangular) {
    SmokerWidget()
} timeline: {
    SmokerEntry(date: .now, todayCount: 6, dailyLimit: 10, isLimitEnabled: true)
}

#Preview(as: .systemSmall) {
    SmokerWidget()
} timeline: {
    SmokerEntry(date: .now, todayCount: 3, dailyLimit: 10, isLimitEnabled: true)
    SmokerEntry(date: .now, todayCount: 9, dailyLimit: 10, isLimitEnabled: true)
    SmokerEntry(date: .now, todayCount: 12, dailyLimit: 10, isLimitEnabled: true)
}
