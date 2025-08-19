import SwiftUI

struct HistoryView: View {
    @ObservedObject var viewModel: SmokeViewModel

    @State private var showingAddSheet = false
    @State private var newCigaretteDate: Date = Date()
    
    var body: some View {
        List {
            ForEach(groupedByMonth.keys.sorted(by: >), id: \.self) { monthStart in
                let daysDict = groupedByMonth[monthStart]!
                Section(header: Text(monthFormatter.string(from: monthStart))) {
                    ForEach(daysDict.keys.sorted(by: >), id: \.self) { dayStart in
                        NavigationLink(destination: DayDetailView(
                            date: dayStart,
                            records: daysDict[dayStart] ?? [],
                            viewModel: viewModel
                        )) {
                            HStack {
                                Text(dayFormatter.string(from: dayStart))
                                    .foregroundColor(.primary)
                                Spacer()
                                Text("\(daysDict[dayStart]?.count ?? 0)")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Historie")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    newCigaretteDate = Date()
                    showingAddSheet = true
                } label: {
                    Label("Přidat", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            NavigationView {
                Form {
                    Section(header: Text("Přidat cigaretu")) {
                        DatePicker("Čas", selection: $newCigaretteDate, displayedComponents: [.date, .hourAndMinute])
                    }
                }
                .navigationTitle("Přidat cigaretu")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Přidat") {
                            viewModel.addCigarette(at: newCigaretteDate)
                            showingAddSheet = false
                        }
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Zrušit") {
                            showingAddSheet = false
                        }
                    }
                }
            }
        }
    }
    
    /// Slouží ke skupinování záznamů podle měsíce -> dne -> záznamy
    private var groupedByMonth: [Date: [Date: [CigaretteRecord]]] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: viewModel.records) { record in
            calendar.startOfDay(for: record.date)
        }
        var months: [Date: [Date: [CigaretteRecord]]] = [:]
        for (day, records) in groups {
            let month = calendar.date(from: calendar.dateComponents([.year, .month], from: day))!
            months[month, default: [:]][day] = records.sorted { $0.date > $1.date }
        }
        return months
    }
    
    private var monthFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "cs_CZ")
        formatter.dateFormat = "LLLL yyyy"
        return formatter
    }
    private var dayFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "cs_CZ")
        formatter.dateFormat = "d. MMMM"
        return formatter
    }
}

struct DayDetailView: View {
    let date: Date
    let records: [CigaretteRecord]
    @ObservedObject var viewModel: SmokeViewModel

    @State private var editingRecord: CigaretteRecord? = nil
    @State private var editingDate: Date = Date()
    @State private var showingEditSheet = false

    var body: some View {
        List {
            ForEach(records) { record in
                HStack {
                    Text(timeFormatter.string(from: record.date))
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundColor(.secondary)
                        .imageScale(.small)
                        .fontWeight(.semibold)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    editingRecord = record
                    editingDate = record.date
                    showingEditSheet = true
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        viewModel.deleteCigarette(record)
                    } label: {
                        Label("Odebrat", systemImage: "minus.circle")
                    }
                    Button {
                        editingRecord = record
                        editingDate = record.date
                        showingEditSheet = true
                    } label: {
                        Label("Upravit čas", systemImage: "pencil")
                    }
                    .tint(.blue)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(dayTitle)
        .sheet(isPresented: $showingEditSheet) {
            NavigationView {
                Form {
                    Section(header: Text("Změnit čas cigarety")) {
                        DatePicker("Čas", selection: $editingDate, displayedComponents: [.date, .hourAndMinute])
                    }
                }
                .navigationTitle("Upravit čas")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Uložit") {
                            if let record = editingRecord {
                                viewModel.updateCigarette(record, to: editingDate)
                            }
                            showingEditSheet = false
                        }
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Zrušit") {
                            showingEditSheet = false
                        }
                    }
                }
            }
        }
    }
    
    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "cs_CZ")
        return formatter
    }
    private var dayTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "cs_CZ")
        formatter.dateFormat = "d. MMMM yyyy"
        return formatter.string(from: date)
    }
}

#Preview {
    NavigationView {
        HistoryView(viewModel: SmokeViewModel())
    }
}
