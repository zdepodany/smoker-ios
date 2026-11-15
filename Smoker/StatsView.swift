import SwiftUI
import Charts
import SwiftData

private struct StatsChartData: Identifiable, Equatable {
    let id: Date
    let label: String
    let count: Int
    let date: Date

    init(label: String, count: Int, date: Date) {
        self.label = label
        self.count = count
        self.date = date
        self.id = date
    }
}

struct StatsView: View {
    @Query private var records: [CigaretteRecord]
    @AppStorage("DailyLimit", store: .smoker) private var dailyLimit = 10
    @AppStorage("PackPrice", store: .smoker) private var packPrice = 120.0
    @AppStorage("CigarettesPerPack", store: .smoker) private var cigarettesPerPack = 20
    @State private var selectedPeriod: Period = .week

    enum Period: String, CaseIterable, Identifiable {
        case week = "Týden"
        case month = "Měsíc"

        var id: String { self.rawValue }
    }

    /// Počet cigaret podle dne – seskupeno jednou, ne filtrováním pro každý sloupec grafu.
    private var countsByDay: [Date: Int] {
        let calendar = Calendar.current
        return Dictionary(grouping: records) { calendar.startOfDay(for: $0.date) }.mapValues(\.count)
    }

    private var chartData: [StatsChartData] {
        let calendar = Calendar.current
        let countsByDay = countsByDay
        let today = calendar.startOfDay(for: Date())
        switch selectedPeriod {
        case .week:
            let days = (0..<7).compactMap { offset -> Date? in
                calendar.date(byAdding: .day, value: -offset, to: today)
            }.reversed()
            let data = days.map { day -> StatsChartData in
                let count = countsByDay[day] ?? 0
                let label = DateFormatter.shortDayFormatter.string(from: day)
                return StatsChartData(label: label, count: count, date: day)
            }
            return Array(data)
        case .month:
            // Kalendářní měsíc: od 1. dne do dneška.
            guard let start = calendar.dateInterval(of: .month, for: today)?.start,
                  let dayCount = calendar.dateComponents([.day], from: start, to: today).day else { return [] }
            let days = (0...dayCount).compactMap { offset -> Date? in
                calendar.date(byAdding: .day, value: offset, to: start)
            }
            return days.map { day in
                StatsChartData(
                    label: DateFormatter.dayOfMonthFormatter.string(from: day),
                    count: countsByDay[day] ?? 0,
                    date: day
                )
            }
        }
    }

    private var total: Int {
        chartData.reduce(0) { $0 + $1.count }
    }
    private var average: Double {
        guard !chartData.isEmpty else { return 0 }
        return Double(total) / Double(chartData.count)
    }
    
    /// Krabičky a útrata se počítají za vybrané období, stejně jako celkový počet.
    private var totalPacks: Double {
        guard cigarettesPerPack > 0 else { return 0 }
        return Double(total) / Double(cigarettesPerPack)
    }
    private var totalSpent: Double {
        totalPacks * packPrice
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 18) {
                    Picker("Období", selection: $selectedPeriod) {
                        ForEach(Period.allCases) { period in
                            Text(period.rawValue).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.top, 8)
                    .padding(.horizontal)

                    Chart {
                        ForEach(chartData) { datapoint in
                            BarMark(
                                x: .value("Den", datapoint.label),
                                y: .value("Počet", datapoint.count)
                            )
                            .foregroundStyle({
                                if datapoint.count == 0 {
                                    Color.gray.opacity(0.1)
                                } else if datapoint.count < Int(dailyLimit) {
                                    Color.green.opacity(0.7)
                                } else if datapoint.count == Int(dailyLimit) {
                                    Color.orange
                                } else {
                                    Color.red
                                }
                            }())
                            .cornerRadius(6)
                            .annotation(position: .top, alignment: .center, spacing: 2) {
                                if datapoint.count > 0 {
                                    Text("\(datapoint.count)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading)
                    }
                    .frame(height: 230)
                    .animation(.spring(response: 0.5, dampingFraction: 0.8), value: chartData)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.background)
                    )
                    .padding(.bottom, 4)
                }
                .listRowInsets(EdgeInsets()) // Chart přes celou šířku
                .listRowBackground(Color.clear)
            }

            Section(header: Text(selectedPeriod == .week ? "Souhrn za posledních 7 dní" : "Souhrn za tento měsíc")) {
                HStack {
                    Text("Celkem")
                    Spacer()
                    Text("\(total)")
                }
                HStack {
                    Text("Průměr/den")
                    Spacer()
                    Text(average, format: .number.precision(.fractionLength(1)))
                }
                HStack {
                    Text("Útrata")
                    Spacer()
                    Text(totalSpent, format: .currency(code: "CZK").precision(.fractionLength(0)))
                }
                HStack {
                    Text("Počet krabiček")
                    Spacer()
                    Text(totalPacks, format: .number.precision(.fractionLength(2)))
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Statistiky")
    }
}

// MARK: - Custom Formatters

fileprivate extension DateFormatter {
    static let shortDayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "cs_CZ")
        f.setLocalizedDateFormatFromTemplate("EE")
        return f
    }()
    static let dayOfMonthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "cs_CZ")
        f.setLocalizedDateFormatFromTemplate("d. MMM")
        return f
    }()
}

#Preview {
    StatsView()
        .modelContainer(for: CigaretteRecord.self, inMemory: true)
}

