// Tento soubor smí být pouze ve widget extension – NE v hlavní aplikaci!
import WidgetKit
import SwiftUI

struct SmokerEntry: TimelineEntry {
    let date: Date
    let todayCount: Int
    let dailyLimit: Int
    let isLimitEnabled: Bool
}

/// Čte stejná data jako `SmokeViewModel` ze sdíleného App Group kontejneru.
struct Provider: TimelineProvider {
    private static let suiteName = "group.com.zdepodany.smoker"

    private struct StoredRecord: Decodable {
        let date: Date
    }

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
        let records = defaults?.data(forKey: "CigaretteRecords")
            .flatMap { try? JSONDecoder().decode([StoredRecord].self, from: $0) } ?? []
        let calendar = Calendar.current
        let today = records.filter { calendar.isDateInToday($0.date) }.count
        return SmokerEntry(
            date: Date(),
            todayCount: today,
            dailyLimit: defaults?.object(forKey: "DailyLimit") as? Int ?? 10,
            isLimitEnabled: defaults?.object(forKey: "IsDailyLimitEnabled") as? Bool ?? true
        )
    }
}

struct SmokerWidgetEntryView: View {
    var entry: SmokerEntry

    private var countColor: Color {
        guard entry.isLimitEnabled, entry.dailyLimit > 0 else { return .primary }
        switch Double(entry.todayCount) / Double(entry.dailyLimit) {
        case ..<0.7: return .green
        case 0.7...1.0: return .orange
        default: return .red
        }
    }

    var body: some View {
        VStack(spacing: 4) {
            Text("Dnes")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(entry.todayCount)")
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .foregroundStyle(countColor)
                .contentTransition(.numericText())
            if entry.isLimitEnabled {
                Text("z \(entry.dailyLimit)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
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
        .supportedFamilies([.systemSmall])
    }
}

#Preview(as: .systemSmall) {
    SmokerWidget()
} timeline: {
    SmokerEntry(date: .now, todayCount: 3, dailyLimit: 10, isLimitEnabled: true)
    SmokerEntry(date: .now, todayCount: 9, dailyLimit: 10, isLimitEnabled: true)
    SmokerEntry(date: .now, todayCount: 12, dailyLimit: 10, isLimitEnabled: true)
}
