import Foundation
import Combine
import CloudKit
import WidgetKit

final class SmokeViewModel: ObservableObject {
    @Published private(set) var records: [CigaretteRecord] = []
    @Published var isSyncing = false
    @Published var syncSuccess: Bool? = nil
    @Published var syncErrorMessage: String? = nil

    // Nové property pro denní limit a jeho zapnutí/vypnutí
    @Published var dailyLimit: Int {
        didSet {
            userDefaults.set(dailyLimit, forKey: "DailyLimit")
            reloadWidgets()
        }
    }
    @Published var isDailyLimitEnabled: Bool {
        didSet {
            userDefaults.set(isDailyLimitEnabled, forKey: "IsDailyLimitEnabled")
            reloadWidgets()
        }
    }

    // Nové property pro cenu a počet cigaret v krabičce
    @Published var packPrice: Double {
        didSet {
            userDefaults.set(packPrice, forKey: "PackPrice")
            reloadWidgets()
        }
    }
    @Published var cigarettesPerPack: Int {
        didSet {
            userDefaults.set(cigarettesPerPack, forKey: "CigarettesPerPack")
            reloadWidgets()
        }
    }

    private let storageKey = "CigaretteRecords"
    private let container = CKContainer(identifier: "iCloud.Smoker")
    private let recordType = "CigaretteRecord"

    // Použití App Group UserDefaults
    private let userDefaults = UserDefaults(suiteName: "group.com.zdepodany.smoker")!

    init() {
        Self.migrateLegacyDefaults(to: userDefaults)

        // Načíst nebo nastavit výchozí hodnoty
        let savedLimit = userDefaults.object(forKey: "DailyLimit") as? Int
        self.dailyLimit = savedLimit ?? 10
        let savedEnabled = userDefaults.object(forKey: "IsDailyLimitEnabled") as? Bool
        self.isDailyLimitEnabled = savedEnabled ?? true

        let savedPackPrice = userDefaults.object(forKey: "PackPrice") as? Double
        self.packPrice = savedPackPrice ?? 120.0

        let savedCigsPerPack = userDefaults.object(forKey: "CigarettesPerPack") as? Int
        self.cigarettesPerPack = savedCigsPerPack ?? 20

        load()
        fetchFromCloud()
    }

    func addCigarette() {
        addCigarette(at: Date())
    }

    func addCigarette(at date: Date) {
        let record = CigaretteRecord(id: UUID(), date: date)
        records.append(record)
        save()
        saveToCloud(record)
    }

    func updateCigarette(_ record: CigaretteRecord, to newDate: Date) {
        guard let idx = records.firstIndex(where: { $0.id == record.id }) else { return }
        let updated = CigaretteRecord(id: record.id, date: newDate)
        records[idx] = updated
        save()
        updateCloudRecord(updated)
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
            userDefaults.set(data, forKey: storageKey)
        }
        reloadWidgets()
    }

    private func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Jednorázově přenese data z původního `UserDefaults.standard` do sdíleného App Group kontejneru.
    private static func migrateLegacyDefaults(to target: UserDefaults) {
        let keys = ["CigaretteRecords", "DailyLimit", "IsDailyLimitEnabled", "PackPrice", "CigarettesPerPack"]
        for key in keys where target.object(forKey: key) == nil {
            if let value = UserDefaults.standard.object(forKey: key) {
                target.set(value, forKey: key)
            }
        }
    }

    private func load() {
        if let data = userDefaults.data(forKey: storageKey),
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

    private func updateCloudRecord(_ record: CigaretteRecord) {
        let recordID = CKRecord.ID(recordName: record.id.uuidString)
        container.privateCloudDatabase.fetch(withRecordID: recordID) { (ckRecord, error) in
            guard let ckRecord = ckRecord, error == nil else {
                print("CloudKit fetch for update error: \(String(describing: error))")
                return
            }
            ckRecord["date"] = record.date as NSDate
            self.container.privateCloudDatabase.save(ckRecord) { saved, error in
                if let error = error {
                    print("CloudKit update error: \(error)")
                }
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

        container.privateCloudDatabase.fetch(
            withQuery: query,
            inZoneWith: nil,
            desiredKeys: ["id", "date"],
            resultsLimit: CKQueryOperation.maximumResults
        ) { result in
            switch result {
            case .success(let match):
                var fetchedRecords: [CigaretteRecord] = []
                for (_, recordResult) in match.matchResults {
                    switch recordResult {
                    case .success(let ckRecord):
                        if let idStr = ckRecord["id"] as? String,
                           let uuid = UUID(uuidString: idStr),
                           let date = ckRecord["date"] as? Date {
                            let record = CigaretteRecord(id: uuid, date: date)
                            fetchedRecords.append(record)
                        }
                    case .failure(let error):
                        print("Record fetch error: \(error)")
                    }
                }
                DispatchQueue.main.async { [weak self] in
                    self?.records = fetchedRecords
                    self?.save()
                    completion?(true, nil)
                }
            case .failure(let error):
                DispatchQueue.main.async {
                    print("CloudKit fetch error: \(error)")
                    completion?(false, error.localizedDescription)
                }
            }
        }
    }

    private func deleteAllFromCloud(records: [CigaretteRecord]) {
        let recordIDs = records.map { CKRecord.ID(recordName: $0.id.uuidString) }
        let op = CKModifyRecordsOperation(recordsToSave: nil, recordIDsToDelete: recordIDs)

        op.perRecordCompletionBlock = { recordOrID, error in
            if let error = error {
                print("CloudKit delete error for \(String(describing: recordOrID)): \(error)")
            }
        }

        op.modifyRecordsResultBlock = { result in
            switch result {
            case .success:
                // All deletes succeeded
                break
            case .failure(let error):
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
