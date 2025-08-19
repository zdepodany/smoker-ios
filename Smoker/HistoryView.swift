import SwiftUI

struct HistoryView: View {
    @ObservedObject var viewModel: SmokeViewModel

    @State private var editingRecord: CigaretteRecord? = nil
    @State private var editingDate: Date = Date()
    @State private var showingEditSheet = false

    @State private var showingAddSheet = false
    @State private var newCigaretteDate: Date = Date()
    
    var body: some View {
        List {
            ForEach(groupedRecords, id: \.key) { (day, records) in
                Section(header: Text(formattedDate(day))) {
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

#Preview {
    HistoryView(viewModel: SmokeViewModel())
}
