import SwiftUI

struct HistoryView: View {
    @ObservedObject var viewModel: SmokeViewModel
    
    var body: some View {
        List {
            ForEach(groupedRecords, id: \.key) { (day, records) in
                Section(header: Text(formattedDate(day))) {
                    ForEach(records) { record in
                        Text(timeFormatter.string(from: record.date))
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    viewModel.deleteCigarette(record)
                                } label: {
                                    Label("Odebrat", systemImage: "minus.circle")
                                }
                            }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Historie")
    }
    
    private var groupedRecords: [(key: Date, value: [CigaretteRecord])] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: viewModel.records) { record in
            calendar.startOfDay(for: record.date)
        }
        return groups.sorted { $0.key > $1.key }
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "cs_CZ")
        return formatter.string(from: date)
    }
    
    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "cs_CZ")
        return formatter
    }
}
