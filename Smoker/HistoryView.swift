import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var records: [CigaretteRecord]

    @State private var showingAddSheet = false

    var body: some View {
        List {
            ForEach(months, id: \.start) { month in
                Section(header: Text(month.start, format: .dateTime.month(.wide).year())) {
                    ForEach(month.days, id: \.start) { day in
                        NavigationLink {
                            DayDetailView(date: day.start)
                        } label: {
                            HStack {
                                Text(day.start, format: .dateTime.day().month(.wide))
                                Spacer()
                                Text("\(day.count)")
                                    .foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(day.start, format: .dateTime.weekday(.wide).day().month(.wide)))
                            .accessibilityValue(cigarettesText(day.count))
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("tab.history")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("history.add", systemImage: "plus")
                }
                .accessibilityHint("history.add.hint")
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            RecordDateSheet(
                title: "record.add.title",
                confirmTitle: "record.add.confirm",
                initialDate: .now
            ) { date in
                modelContext.insert(CigaretteRecord(date: date))
            }
        }
    }

    private struct Day { let start: Date; let count: Int }
    private struct Month { let start: Date; let days: [Day] }

    /// Záznamy seskupené měsíc → den, od nejnovějšího.
    private var months: [Month] {
        let calendar = Calendar.current
        let perDay = Dictionary(grouping: records) { calendar.startOfDay(for: $0.date) }.mapValues(\.count)
        let perMonth = Dictionary(grouping: perDay.keys) { day in
            calendar.dateInterval(of: .month, for: day)?.start ?? day
        }
        return perMonth.keys.sorted(by: >).map { month in
            Month(
                start: month,
                days: (perMonth[month] ?? []).sorted(by: >).map { Day(start: $0, count: perDay[$0] ?? 0) }
            )
        }
    }
}

struct DayDetailView: View {
    let date: Date

    @Environment(\.modelContext) private var modelContext
    @Query private var records: [CigaretteRecord]
    @State private var editingRecord: CigaretteRecord?

    init(date: Date) {
        self.date = date
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        _records = Query(
            filter: #Predicate<CigaretteRecord> { $0.date >= start && $0.date < end },
            sort: \.date,
            order: .reverse
        )
    }

    var body: some View {
        List {
            ForEach(records) { record in
                Button {
                    editingRecord = record
                } label: {
                    HStack {
                        Text(record.date, format: .dateTime.hour().minute())
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                            .imageScale(.small)
                            .fontWeight(.semibold)
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityHint("day.edit.hint")
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        modelContext.delete(record)
                    } label: {
                        Label("day.remove", systemImage: "minus.circle")
                    }
                    Button {
                        editingRecord = record
                    } label: {
                        Label("day.editTime", systemImage: "pencil")
                    }
                    .tint(.blue)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Text(date, format: .dateTime.day().month(.wide).year()))
        .sheet(item: $editingRecord) { record in
            RecordDateSheet(
                title: "record.edit.title",
                confirmTitle: "record.edit.confirm",
                initialDate: record.date
            ) { newDate in
                record.date = newDate
            }
        }
    }
}

/// Sdílený formulář pro přidání i úpravu času cigarety.
private struct RecordDateSheet: View {
    let title: LocalizedStringKey
    let confirmTitle: LocalizedStringKey
    let onSave: (Date) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var date: Date

    init(title: LocalizedStringKey, confirmTitle: LocalizedStringKey, initialDate: Date, onSave: @escaping (Date) -> Void) {
        self.title = title
        self.confirmTitle = confirmTitle
        self.onSave = onSave
        _date = State(initialValue: initialDate)
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("record.time", selection: $date, displayedComponents: [.date, .hourAndMinute])
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(confirmTitle) {
                        onSave(date)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    NavigationStack {
        HistoryView()
    }
    .modelContainer(for: CigaretteRecord.self, inMemory: true)
}
