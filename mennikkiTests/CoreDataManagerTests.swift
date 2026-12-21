//
//  CoreDataManagerTests.swift
//  mennikkiTests
//

import Testing
import Foundation
import CoreData
@testable import mennikki

/// CoreDataManager のテスト。記録の読み書きにはインメモリのストアを使い、端末上の実データには書き込まない
@MainActor
struct CoreDataManagerTests {

    // MARK: - 記録の読み書き

    @Test("インメモリのストアで、記録の作成と取得ができる")
    func createAndFetchRecord() throws {
        let manager = CoreDataManager(inMemory: true)
        let visitDate = Date(timeIntervalSince1970: 1_700_000_000)

        let created = manager.createRecord(
            storeName: "テスト軒",
            ramenType: .shoyu,
            visitDate: visitDate,
            cost: 900,
            rating: 4,
            comment: "あっさり",
            prefecture: .tokyo
        )
        #expect(created != nil)

        let records = manager.fetchAllRecords()
        #expect(records.count == 1)
        let record = try #require(records.first)
        #expect(record.storeName == "テスト軒")
        #expect(record.ramenType == RamenType.shoyu.rawValue)
        #expect(record.visitDate == visitDate)
        #expect(record.cost == 900)
        #expect(record.rating == 4)
        #expect(record.comment == "あっさり")
        #expect(record.prefecture == Prefecture.tokyo.rawValue)
        #expect(record.isFavorite == false)
    }

    @Test("新しく作ったインメモリのストアは、空の状態から始まる")
    func newStoreStartsEmpty() {
        let manager = CoreDataManager(inMemory: true)

        #expect(manager.fetchAllRecords().isEmpty)
    }

    @Test("インメモリのストア同士で、データが共有されない")
    func storesAreIsolated() {
        let first = CoreDataManager(inMemory: true)
        first.createRecord(storeName: "一軒目", ramenType: .miso, visitDate: Date())

        let second = CoreDataManager(inMemory: true)

        #expect(first.fetchAllRecords().count == 1)
        #expect(second.fetchAllRecords().isEmpty)
    }

    // MARK: - お気に入り

    @Test("お気に入りでない記録を切り替えると、お気に入りの状態が保存先に書かれる")
    func toggleFavoriteOnSavesToStore() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try #require(manager.createRecord(storeName: "テスト軒", ramenType: .shoyu, visitDate: Date(), isFavorite: false))

        let isSaved = manager.toggleFavorite(record)

        #expect(isSaved)
        #expect(try savedFavoriteCount(in: manager) == 1)
    }

    @Test("お気に入りの記録を切り替えると、お気に入りでない状態が保存先に書かれる")
    func toggleFavoriteOffSavesToStore() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try #require(manager.createRecord(storeName: "テスト軒", ramenType: .shoyu, visitDate: Date(), isFavorite: true))

        let isSaved = manager.toggleFavorite(record)

        #expect(isSaved)
        #expect(try savedFavoriteCount(in: manager) == 0)
    }

    // MARK: - 登録済みの種類

    @Test("登録済みの記録に含まれる種類だけを、重複なく取得できる")
    func fetchRegisteredRamenTypesWithoutDuplicates() {
        let manager = CoreDataManager(inMemory: true)
        manager.createRecord(storeName: "一軒目", ramenType: .shoyu, visitDate: Date())
        manager.createRecord(storeName: "二軒目", ramenType: .shoyu, visitDate: Date())
        manager.createRecord(storeName: "三軒目", ramenType: .miso, visitDate: Date())

        #expect(manager.fetchRegisteredRamenTypes() == [.shoyu, .miso])
    }

    @Test("記録が 0 件のときは、登録済みの種類の取得結果が空になる")
    func fetchRegisteredRamenTypesWhenEmpty() {
        let manager = CoreDataManager(inMemory: true)

        #expect(manager.fetchRegisteredRamenTypes().isEmpty)
    }

    @Test("取得した種類の並び順が、RamenType の定義順になっている")
    func fetchRegisteredRamenTypesInDefinitionOrder() {
        let manager = CoreDataManager(inMemory: true)
        manager.createRecord(storeName: "一軒目", ramenType: .iekei, visitDate: Date())
        manager.createRecord(storeName: "二軒目", ramenType: .shoyu, visitDate: Date())
        manager.createRecord(storeName: "三軒目", ramenType: .tonkotsu, visitDate: Date())

        #expect(manager.fetchRegisteredRamenTypes() == [.shoyu, .tonkotsu, .iekei])
    }

    // MARK: - 並び順

    @Test("訪問日が同じ記録は、作成日時の新しい順に並ぶ（全件・お気に入り・検索の読み出し）")
    func sameVisitDateSortsByNewestCreated() throws {
        let manager = CoreDataManager(inMemory: true)
        let visitDate = Date(timeIntervalSince1970: 1_700_000_000)
        let base = Date(timeIntervalSince1970: 1_800_000_000)
        // 作った順（A → B → C）と作成日時の新しい順（B → A → C）をずらし、作った順に並んだだけでは通らないようにする
        let createdOffsets: [(name: String, seconds: TimeInterval)] = [("A", 1), ("B", 2), ("C", 0)]
        for (name, seconds) in createdOffsets {
            let record = try #require(manager.createRecord(storeName: name, ramenType: .shoyu, visitDate: visitDate, isFavorite: true))
            record.createdAt = base.addingTimeInterval(seconds)
        }
        manager.saveIfNeeded()

        #expect(manager.fetchAllRecords().map(\.storeName) == ["B", "A", "C"])
        #expect(manager.fetchFavoriteRecords().map(\.storeName) == ["B", "A", "C"])
        #expect(manager.searchRecords().map(\.storeName) == ["B", "A", "C"])
    }

    @Test("訪問日が違う記録は、作成日時に関係なく、訪問日の新しい順に並ぶ")
    func differentVisitDatesSortByNewestVisit() throws {
        let manager = CoreDataManager(inMemory: true)
        let newerVisit = Date(timeIntervalSince1970: 1_700_000_000)
        let olderVisit = newerVisit.addingTimeInterval(-86_400)
        let base = Date(timeIntervalSince1970: 1_800_000_000)
        let newer = try #require(manager.createRecord(storeName: "新しい訪問日", ramenType: .shoyu, visitDate: newerVisit))
        newer.createdAt = base
        let older = try #require(manager.createRecord(storeName: "古い訪問日", ramenType: .shoyu, visitDate: olderVisit))
        older.createdAt = base.addingTimeInterval(10)
        manager.saveIfNeeded()

        #expect(manager.fetchAllRecords().map(\.storeName) == ["新しい訪問日", "古い訪問日"])
    }

    // MARK: - ストアの保存先

    @Test("アプリ本体のストアは、既定の場所の mennikki.sqlite に保存される SQLite ストアである")
    func sharedStoreIsSQLiteFileAtDefaultLocation() throws {
        let store = try sharedStore()
        let expectedURL = NSPersistentContainer.defaultDirectoryURL().appendingPathComponent("mennikki.sqlite")

        #expect(store.type == NSSQLiteStoreType)
        #expect(store.url?.standardizedFileURL == expectedURL.standardizedFileURL)
    }

    @Test("アプリ本体のストアのファイル保護は complete である")
    func sharedStoreUsesCompleteFileProtection() throws {
        let store = try sharedStore()

        #expect(store.options?[NSPersistentStoreFileProtectionKey] as? FileProtectionType == .complete)
    }

    @Test("インメモリのストアは、端末上のファイルを保存先にしない")
    func inMemoryStoreDoesNotUseFileOnDevice() throws {
        let manager = CoreDataManager(inMemory: true)
        let store = try #require(manager.viewContext?.persistentStoreCoordinator?.persistentStores.first)

        #expect(store.url?.path == "/dev/null")
    }

    // MARK: - ストアを開けたかどうか

    @Test("インメモリのストアを開けたときは、開けたと返す")
    func inMemoryStoreIsAvailable() {
        let manager = CoreDataManager(inMemory: true)

        #expect(manager.isStoreAvailable)
    }

    @Test("保存先を指定すると、その場所にストアを作って開ける")
    func storeAtGivenURLIsAvailable() throws {
        let storeURL = try TemporaryStore.makeURL()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let manager = CoreDataManager(inMemory: false, storeURL: storeURL)

        #expect(manager.isStoreAvailable)
        let store = try #require(manager.viewContext?.persistentStoreCoordinator?.persistentStores.first)
        #expect(store.url?.standardizedFileURL == storeURL.standardizedFileURL)
    }

    @Test("データベースではないファイルが保存先にあるときは、開けなかったと返す")
    func brokenStoreFileIsNotAvailable() throws {
        let storeURL = try TemporaryStore.makeBrokenFile()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let manager = CoreDataManager(inMemory: false, storeURL: storeURL)

        #expect(manager.isStoreAvailable == false)
    }

    @Test("開けなかったときは、記録を書き込まず、保存先のファイルを消したり書き換えたり、ほかのファイルを作ったりしない")
    func brokenStoreFileIsLeftAsIs() throws {
        let storeURL = try TemporaryStore.makeBrokenFile()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let storeDirectory = storeURL.deletingLastPathComponent()
        let originalData = try Data(contentsOf: storeURL)
        let originalFileNames = try TemporaryStore.fileNames(in: storeDirectory)
        let manager = CoreDataManager(inMemory: false, storeURL: storeURL)

        let createdRecord = manager.createRecord(storeName: "テスト軒", ramenType: .shoyu, visitDate: Date())

        #expect(createdRecord == nil)
        #expect(manager.fetchAllRecords().isEmpty)
        #expect(try Data(contentsOf: storeURL) == originalData)
        // SQLite の作業用のファイル（-wal、-shm）なども、増えていない
        #expect(try TemporaryStore.fileNames(in: storeDirectory) == originalFileNames)
    }

    // MARK: - 開き直す

    @Test("開けなかったあと、開ける状態に戻してから開き直すと、開けたと返し、前に保存した記録を読める")
    func reopenAfterStoreBecomesReadable() throws {
        let storeURL = try TemporaryStore.makeURL()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let writer = CoreDataManager(inMemory: false, storeURL: storeURL)
        try #require(writer.createRecord(storeName: "テスト軒", ramenType: .shoyu, visitDate: Date()) != nil)
        try TemporaryStore.setAccessible(false, at: storeURL)
        let manager = CoreDataManager(inMemory: false, storeURL: storeURL)
        try #require(manager.isStoreAvailable == false)
        // アプリと同じく、読めない間に開き直しても、開けない
        #expect(manager.reopenStoreIfNeeded() == false)

        try TemporaryStore.setAccessible(true, at: storeURL)

        #expect(manager.reopenStoreIfNeeded())
        #expect(manager.isStoreAvailable)
        #expect(manager.fetchAllRecords().map(\.storeName) == ["テスト軒"])
    }

    @Test("開けているときに開き直しても、二重には開かず、記録も変わらない")
    func reopenWhileStoreIsOpenKeepsSingleStore() throws {
        let storeURL = try TemporaryStore.makeURL()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let manager = CoreDataManager(inMemory: false, storeURL: storeURL)
        try #require(manager.createRecord(storeName: "テスト軒", ramenType: .shoyu, visitDate: Date()) != nil)

        #expect(manager.reopenStoreIfNeeded())
        #expect(manager.viewContext?.persistentStoreCoordinator?.persistentStores.count == 1)
        #expect(manager.fetchAllRecords().map(\.storeName) == ["テスト軒"])
    }

    @Test("開けないままで開き直すと、開けなかったと返し、記録を書き込まず、保存先のファイルを消したり書き換えたり、ほかのファイルを作ったりしない")
    func reopenWhileStoreIsBrokenLeavesFileAsIs() throws {
        let storeURL = try TemporaryStore.makeBrokenFile()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let storeDirectory = storeURL.deletingLastPathComponent()
        let originalData = try Data(contentsOf: storeURL)
        let originalFileNames = try TemporaryStore.fileNames(in: storeDirectory)
        let manager = CoreDataManager(inMemory: false, storeURL: storeURL)
        try #require(manager.isStoreAvailable == false)

        #expect(manager.reopenStoreIfNeeded() == false)
        #expect(manager.createRecord(storeName: "テスト軒", ramenType: .shoyu, visitDate: Date()) == nil)
        #expect(try Data(contentsOf: storeURL) == originalData)
        #expect(try TemporaryStore.fileNames(in: storeDirectory) == originalFileNames)
    }

    // MARK: - データの形の移し替え

    @Test("今の形でも、記録の形は版 1 と同じ（記録の欄を変えていない）")
    func recordEntityIsSameAsVersion1() throws {
        let version1Model = try ModelVersion1Store.loadModel()
        let manager = CoreDataManager(inMemory: true)
        let currentModel = try #require(manager.viewContext?.persistentStoreCoordinator?.managedObjectModel)

        let version1Record = try #require(version1Model.entitiesByName["Record"])
        let currentRecord = try #require(currentModel.entitiesByName["Record"])
        #expect(currentRecord.versionHash == version1Record.versionHash)
    }

    @Test("版 1 の形で保存した記録は、今の形で開いても、件数と、すべての欄の値（写真を含む）が変わらない")
    func recordsSavedInVersion1AreKeptAfterMigration() throws {
        let storeURL = try TemporaryStore.makeURL()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let savedRecords: [ModelVersion1Store.RecordValues] = [.allFieldsFilled, .requiredFieldsOnly]
        try ModelVersion1Store.create(at: storeURL, records: savedRecords)

        let manager = CoreDataManager(inMemory: false, storeURL: storeURL)

        #expect(manager.isStoreAvailable)
        let migratedRecords = manager.fetchAllRecords().map(ModelVersion1Store.RecordValues.init)
        #expect(migratedRecords == savedRecords)
    }

    @Test("版 1 の形の保存ファイルを開いたあと、行きたいお店を足して保存でき、記録は変わらない")
    func shopToVisitCanBeSavedAfterMigration() throws {
        let storeURL = try TemporaryStore.makeURL()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        try ModelVersion1Store.create(at: storeURL, records: [.requiredFieldsOnly])
        let manager = CoreDataManager(inMemory: false, storeURL: storeURL)

        #expect(manager.createShopToVisit(storeName: "麺屋 鈴木") != nil)

        // 保存先に書かれたかを、別に開いて確かめる
        let reopened = CoreDataManager(inMemory: false, storeURL: storeURL)
        #expect(try shopNames(in: reopened) == ["麺屋 鈴木"])
        #expect(reopened.fetchAllRecords().map(ModelVersion1Store.RecordValues.init) == [.requiredFieldsOnly])
    }

    // MARK: - 行きたいお店

    @Test("行きたいお店を作ると、店名と作成日時が入って、保存先に書かれる")
    func createShopToVisitSavesShop() throws {
        let manager = CoreDataManager(inMemory: true)

        let shop = try #require(manager.createShopToVisit(storeName: "麺屋 鈴木"))

        #expect(shop.storeName == "麺屋 鈴木")
        #expect(shop.createdAt != nil)
        #expect(shop.id != nil)
        #expect(try savedShopCount(in: manager) == 1)
    }

    @Test("行きたいお店の店名を変えると、保存先に書かれる")
    func updateShopToVisitSavesStoreName() throws {
        let manager = CoreDataManager(inMemory: true)
        let shop = try #require(manager.createShopToVisit(storeName: "麺屋 鈴木"))

        #expect(manager.updateShopToVisit(shop, storeName: "麺屋 佐藤"))

        #expect(try shopNames(in: manager) == ["麺屋 佐藤"])
        #expect(manager.viewContext?.hasChanges == false)
    }

    @Test("行きたいお店を消すと、保存先から消え、記録は変わらない")
    func deleteShopToVisitKeepsRecords() throws {
        let manager = CoreDataManager(inMemory: true)
        try #require(manager.createRecord(storeName: "テスト軒", ramenType: .shoyu, visitDate: Date()) != nil)
        let shop = try #require(manager.createShopToVisit(storeName: "麺屋 鈴木"))

        #expect(manager.deleteShopToVisit(shop))

        #expect(try savedShopCount(in: manager) == 0)
        #expect(manager.fetchAllRecords().map(\.storeName) == ["テスト軒"])
    }

    @Test("ストアを開けなかったときは、行きたいお店を書き込まない")
    func createShopToVisitFailsWhenStoreIsNotAvailable() throws {
        let storeURL = try TemporaryStore.makeBrokenFile()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let originalData = try Data(contentsOf: storeURL)
        let manager = CoreDataManager(inMemory: false, storeURL: storeURL)

        #expect(manager.createShopToVisit(storeName: "麺屋 鈴木") == nil)
        #expect(try Data(contentsOf: storeURL) == originalData)
    }

    // MARK: - Helper Methods

    /// 保存先に書かれた、行きたいお店の店名（作った日時の新しい順）。
    /// viewContext から読むと、まだ保存していない変更も含まれるので、別のコンテキストから読む
    private func shopNames(in manager: CoreDataManager) throws -> [String] {
        let context = manager.newBackgroundContext()
        return try context.performAndWait {
            let request: NSFetchRequest<ShopToVisit> = ShopToVisit.fetchRequest()
            request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]
            return try context.fetch(request).compactMap(\.storeName)
        }
    }

    /// 保存先に書かれた、行きたいお店の数
    private func savedShopCount(in manager: CoreDataManager) throws -> Int {
        try shopNames(in: manager).count
    }

    /// 保存先に書かれた、お気に入りの記録の数。
    /// viewContext から読むと、まだ保存していない変更も含まれ、保存したかを確かめられないので、別のコンテキストから読む
    private func savedFavoriteCount(in manager: CoreDataManager) throws -> Int {
        let context = manager.newBackgroundContext()
        return try context.performAndWait {
            let request: NSFetchRequest<Record> = Record.fetchRequest()
            request.predicate = NSPredicate(format: "isFavorite == true")
            return try context.count(for: request)
        }
    }

    /// アプリ本体が使うストア。設定の確認だけに使い、書き込まない
    private func sharedStore() throws -> NSPersistentStore {
        try #require(CoreDataManager.shared.viewContext?.persistentStoreCoordinator?.persistentStores.first)
    }
}
