//
//  ContentView.swift
//  Smoker
//
//  Created by Zdeněk Podaný on 16.08.2025.
//

import SwiftUI
import Combine
import CloudKit

// MARK: - Model

struct CigaretteRecord: Identifiable, Codable {
    let id: UUID
    let date: Date
}

// MARK: - ViewModel

final class SmokeViewModel: ObservableObject {
    @Published private(set) var records: [CigaretteRecord] = []
    @Published var isSyncing = false
    @Published var syncSuccess: Bool? = nil
    @Published var syncErrorMessage: String? = nil
    
    private let storageKey = "CigaretteRecords"
    private let container = CKContainer(identifier: "iCloud.Smoker")
    private let recordType = "CigaretteRecord"
    
    init() {
        load()
        fetchFromCloud()
    }
    
    func addCigarette() {
        let record = CigaretteRecord(id: UUID(), date: Date())
        records.append(record)
        save()
        saveToCloud(record)
    }
    
    func resetAll() {
        // Smažeme lokálně i z iCloudu
        let toDelete = records
        records.removeAll()
        save()
        deleteAllFromCloud(records: toDelete)
    }
    
    private func save() {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
    
    private func load() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([CigaretteRecord].self, from: data) {
            records = decoded
        }
    }
    
    // MARK: - CloudKit
    
    private func saveToCloud(_ record: CigaretteRecord) {
        let ckRecord = CKRecord(recordType: recordType, recordID: CKRecord.ID(recordName: record.id.uuidString))
        ckRecord["id"] = record.id.uuidString as NSString
        ckRecord["date"] = record.date as NSDate
        
        container.privateCloudDatabase.save(ckRecord) { savedRecord, error in
            if let error = error {
                print("CloudKit save error: \(error)")
            }
        }
    }
    
    func syncWithCloud() {
        isSyncing = true
        syncSuccess = nil
        syncErrorMessage = nil
        fetchFromCloud { [weak self] success, errorMessage in
            DispatchQueue.main.async {
                self?.isSyncing = false
                self?.syncSuccess = success
                self?.syncErrorMessage = errorMessage
            }
        }
    }
    
    private func fetchFromCloud(completion: ((Bool, String?) -> Void)? = nil) {
        let query = CKQuery(recordType: recordType, predicate: NSPredicate(value: true))
        let sort = NSSortDescriptor(key: "date", ascending: true)
        query.sortDescriptors = [sort]
        
        container.privateCloudDatabase.perform(query, inZoneWith: nil) { [weak self] records, error in
            if let error = error {
                print("CloudKit fetch error: \(error)")
                completion?(false, error.localizedDescription)
                return
            }
            guard let records = records else {
                completion?(false, "Neznámá chyba při načítání z iCloudu.")
                return
            }
            let mapped = records.compactMap { rec -> CigaretteRecord? in
                guard let idStr = rec["id"] as? String,
                      let uuid = UUID(uuidString: idStr),
                      let date = rec["date"] as? Date
                else { return nil }
                return CigaretteRecord(id: uuid, date: date)
            }
            DispatchQueue.main.async {
                self?.records = mapped
                self?.save() // Ulož i lokálně pro offline
                completion?(true, nil)
            }
        }
    }
    
    private func deleteAllFromCloud(records: [CigaretteRecord]) {
        let recordIDs = records.map { CKRecord.ID(recordName: $0.id.uuidString) }
        let op = CKModifyRecordsOperation(recordsToSave: nil, recordIDsToDelete: recordIDs)
        op.modifyRecordsCompletionBlock = { _, deleted, error in
            if let error = error {
                print("CloudKit delete error: \(error)")
            }
        }
        container.privateCloudDatabase.add(op)
    }
    
    // Helper to group by day
    func records(for date: Date) -> [CigaretteRecord] {
        let calendar = Calendar.current
        return records.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }
    
    var todayCount: Int {
        records(for: Date()).count
    }
    
    var allTimeCount: Int {
        records.count
    }
}

// MARK: - Views

struct CounterView: View {
    @ObservedObject var viewModel: SmokeViewModel
    
    var body: some View {
        VStack(spacing: 32) {
            Text("Dnes vykouřeno")
                .font(.headline)
            Text("\(viewModel.todayCount)")
                .font(.system(size: 48, weight: .bold))
                .padding(.bottom, 16)
            
            Text("Celkem vykouřeno")
                .font(.subheadline)
            Text("\(viewModel.allTimeCount)")
                .font(.title2)
            
            Button(action: {
                viewModel.addCigarette()
            }) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Přidat cigaretu")
                }
                .font(.title2)
                .padding()
                .background(Color.accentColor.opacity(0.15))
                .cornerRadius(12)
            }
            .padding(.top, 32)
            
            Spacer()
        }
        .padding()
    }
}

struct HistoryView: View {
    @ObservedObject var viewModel: SmokeViewModel
    
    var body: some View {
        List {
            ForEach(groupedRecords, id: \.key) { (day, records) in
                Section(header: Text(formattedDate(day))) {
                    ForEach(records) { record in
                        Text(timeFormatter.string(from: record.date))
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

struct SettingsView: View {
    @ObservedObject var viewModel: SmokeViewModel
    @State private var showResetAlert = false
    @State private var showSyncErrorAlert = false
    
    var body: some View {
        Form {
            Section {
                Button(role: .destructive) {
                    showResetAlert = true
                } label: {
                    Text("Vymazat vše")
                }
                Button {
                    viewModel.syncWithCloud()
                } label: {
                    if viewModel.isSyncing {
                        HStack {
                            ProgressView()
                            Text("Synchronizuji…")
                        }
                    } else if viewModel.syncSuccess == true {
                        Label("Synchronizováno", systemImage: "checkmark.circle")
                            .foregroundColor(.accentColor)
                    } else if viewModel.syncSuccess == false {
                        Label("Chyba synchronizace", systemImage: "exclamationmark.triangle")
                            .foregroundColor(.red)
                    } else {
                        Label("Synchronizovat s iCloudem", systemImage: "arrow.clockwise.circle")
                    }
                }
                .disabled(viewModel.isSyncing)
            } footer: {
                Text("Tato akce smaže veškerou historii.")
            }
        }
        .navigationTitle("Nastavení")
        .alert("Opravdu chcete smazat všechna data?", isPresented: $showResetAlert) {
            Button("Zrušit", role: .cancel) {}
            Button("Smazat vše", role: .destructive) {
                viewModel.resetAll()
            }
        }
        .onChange(of: viewModel.syncErrorMessage) { newValue in
            showSyncErrorAlert = newValue != nil
        }
        .alert("Chyba synchronizace", isPresented: $showSyncErrorAlert, presenting: viewModel.syncErrorMessage) { _ in
            Button("OK", role: .cancel) {}
        } message: { errorMsg in
            Text(errorMsg)
        }
    }
}

// MARK: - Main ContentView

struct ContentView: View {
    @StateObject private var viewModel = SmokeViewModel()
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationView {
                CounterView(viewModel: viewModel)
                    .navigationTitle("Počítadlo")
            }
            .tabItem {
                Label("Počítadlo", systemImage: "plus.circle")
            }
            .tag(0)
            
            NavigationView {
                HistoryView(viewModel: viewModel)
            }
            .tabItem {
                Label("Historie", systemImage: "clock.arrow.circlepath")
            }
            .tag(1)
            
            NavigationView {
                SettingsView(viewModel: viewModel)
            }
            .tabItem {
                Label("Nastavení", systemImage: "gear")
            }
            .tag(2)
        }
    }
}

#Preview {
    ContentView()
}
