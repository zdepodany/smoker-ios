import Foundation
import Combine
import CloudKit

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
    
    func deleteCigarette(_ record: CigaretteRecord) {
        if let idx = records.firstIndex(where: { $0.id == record.id }) {
            records.remove(at: idx)
            save()
            deleteFromCloud(record)
        }
    }
    
    func removeLastCigarette() {
        guard let last = records.sorted(by: { $0.date > $1.date }).first else { return }
        deleteCigarette(last)
    }
    
    func resetAll() {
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
    
    private func deleteFromCloud(_ record: CigaretteRecord) {
        let recordID = CKRecord.ID(recordName: record.id.uuidString)
        container.privateCloudDatabase.delete(withRecordID: recordID) { deletedID, error in
            if let error = error {
                print("CloudKit single delete error: \(error)")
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
                self?.save()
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
