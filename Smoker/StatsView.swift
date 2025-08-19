import SwiftUI
import Charts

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
    @ObservedObject var viewModel: SmokeViewModel
    @State private var selectedPeriod: Period = .week

    enum Period: String, CaseIterable, Identifiable {
        case week = "Týden"
        case month = "Měsíc"

        var id: String { self.rawValue }
    }

    private var chartData: [StatsChartData] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        switch selectedPeriod {
        case .week:
            let days = (0..<7).compactMap { offset -> Date? in
                calendar.date(byAdding: .day, value: -offset, to: today)
            }.reversed()
            let data = days.map { day -> StatsChartData in
                let count = viewModel.records(for: day).count
                let label = DateFormatter.shortDayFormatter.string(from: day)
                return StatsChartData(label: label, count: count, date: day)
            }
            return Array(data)
        case .month:
            guard let start = calendar.date(byAdding: .day, value: -29, to: today) else { return [] }
            let days = (0..<30).compactMap { offset -> Date? in
                calendar.date(byAdding: .day, value: offset, to: start)
            }
            let data = days.map { day -> StatsChartData in
                let count = viewModel.records(for: day).count
                let label = DateFormatter.dayOfMonthFormatter.string(from: day)
                return StatsChartData(label: label, count: count, date: day)
            }
            return Array(data)
        }
    }

    private var total: Int {
        chartData.reduce(0) { $0 + $1.count }
    }
    private var average: Double {
        guard !chartData.isEmpty else { return 0 }
        return Double(total) / Double(chartData.count)
    }
    
    private var totalCigarettes: Int {
        viewModel.records.count
    }
    private var totalPacks: Double {
        guard viewModel.cigarettesPerPack > 0 else { return 0 }
        return Double(totalCigarettes) / Double(viewModel.cigarettesPerPack)
    }
    private var totalSpent: Double {
        totalPacks * viewModel.packPrice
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
                                } else if datapoint.count < Int(viewModel.dailyLimit) {
                                    Color.green.opacity(0.7)
                                } else if datapoint.count == Int(viewModel.dailyLimit) {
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

            Section(header: Text("Souhrn")) {
                HStack {
                    Text("Celkem")
                    Spacer()
                    Text("\(total)")
                }
                HStack {
                    Text("Průměr/den")
                    Spacer()
                    Text(String(format: "%.1f", average))
                }
                HStack {
                    Text("Prokouřené peníze")
                    Spacer()
                    Text(String(format: "%.0f Kč", totalSpent))
                }
                HStack {
                    Text("Počet krabiček")
                    Spacer()
                    Text(String(format: "%.2f", totalPacks))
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
    StatsView(viewModel: SmokeViewModel())
}

