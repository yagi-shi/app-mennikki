//
//  CoreDataManager.swift
//  mennikki
//
//  Created by Claude on 2026/02/07.
//

import Foundation
import CoreData
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.mennikki", category: "CoreData")

/// Core Dataの操作を管理するシングルトンクラス
class CoreDataManager {

    // MARK: - Singleton

    static let shared = CoreDataManager(inMemory: false)

    /// ストアをメモリ上に作るかどうか
    private let inMemory: Bool

    /// ストアの保存先。nil のときは、Core Data の既定の場所（アプリ本体の保存先）を使う
    private let storeURL: URL?

    /// - Parameters:
    ///   - inMemory: true の場合、ストアをメモリ上に作り、端末には保存しない（テスト用）。
    ///     アプリ本体は `shared` を使う
    ///   - storeURL: ストアの保存先（テスト用）。開けなかったときの動きを、本番の保存先を使わずに確かめるために使う。
    ///     `inMemory` が true のときは使わない。省くと、アプリ本体と同じ既定の場所になる
    init(inMemory: Bool, storeURL: URL? = nil) {
        self.inMemory = inMemory
        self.storeURL = storeURL
    }

    // MARK: - Core Data Stack

    /// データモデルの名前（ストアのファイル名にも使われる）
    private static let modelName = "mennikki"

    /// 全インスタンスで共有するデータモデル。
    /// コンテナごとに読み込むと Record のエンティティ定義が重複し、Core Data が一意に特定できなくなる。
    /// データの形は版を分けていて（mennikki.xcdatamodeld）、ここで読むのは今の版。
    /// 前の版で保存したストアは、開くときに Core Data が自動で今の版に移し替える（自動で移し替える設定は既定で有効で、変えていない）
    private static let managedObjectModel: NSManagedObjectModel? = {
        guard let url = Bundle(for: CoreDataManager.self).url(forResource: modelName, withExtension: "momd") else {
            return nil
        }
        return NSManagedObjectModel(contentsOf: url)
    }()

    /// ストアが正常に読み込まれたかどうか
    private var isStoreLoaded = false

    /// Persistent Container
    private lazy var persistentContainer: NSPersistentContainer = {
        let container: NSPersistentContainer
        if let model = Self.managedObjectModel {
            container = NSPersistentContainer(name: Self.modelName, managedObjectModel: model)
        } else {
            container = NSPersistentContainer(name: Self.modelName)
        }
        let description = container.persistentStoreDescriptions.first
        if self.inMemory {
            // 保存先を /dev/null にすると、SQLite ストアがメモリ上に作られる
            description?.url = URL(fileURLWithPath: "/dev/null")
        } else {
            if let storeURL = self.storeURL {
                description?.url = storeURL
            }
            // 端末ロック中のデータアクセスを防止
            description?.setOption(
                FileProtectionType.complete as NSObject,
                forKey: NSPersistentStoreFileProtectionKey
            )
        }
        loadStores(of: container)
        return container
    }()

    /// ストアを開く。開けたら `isStoreLoaded` を true にする。
    /// 開けなかったときは、値を変えない。開けているときにもう一度開いて失敗しても（二重に開くエラー）、開けていない状態にしないため
    private func loadStores(of container: NSPersistentContainer) {
        container.loadPersistentStores { [weak self] _, error in
            if let error = error as NSError? {
                // 原因を調べられるように、エラーの種類と番号も残す。ファイルの場所は、端末の中のアプリのフォルダの ID が入るので残さない
                // NSSQLiteErrorDomain は、Apple の資料ではエラーの domain の名前。userInfo にこの名前で番号が入ることは、端末のログで確かめた
                let sqliteErrorCode = error.userInfo[NSSQLiteErrorDomain].map { "\($0)" } ?? "none"
                logger.error("Persistent store load error: \(error.domain, privacy: .public) \(error.code, privacy: .public), SQLite: \(sqliteErrorCode, privacy: .public), \(error.localizedDescription, privacy: .public)")
            } else {
                self?.isStoreLoaded = true
            }
        }
    }

    /// 保存したデータ（ストア）を開けたかどうか。まだ開いていなければ、ここで開く。
    /// 開けなかったときは、記録の読み書きをしない（`viewContext` が nil を返す）
    var isStoreAvailable: Bool {
        dispatchPrecondition(condition: .onQueue(.main))
        // persistentContainer へのアクセスで lazy 初期化 → loadPersistentStores → isStoreLoaded が決まる。
        // SQLite のストアは既定で同期で開く（shouldAddStoreAsynchronously が false）ので、ここで値が決まっている。
        // 非同期で開くように変えると、開けるストアでも false を返すので、変えるときはこの処理も見直す
        _ = persistentContainer
        return isStoreLoaded
    }

    /// 開けていなければ、もう一度開く。開けたかどうかを返す。
    /// 端末のロック中などに、データの保護でファイルを読めずに開けなかったとき、保護が解けてから開き直すために使う。
    /// 開けているときは何もしない（もう一度開くと、Core Data が同じストアを二重に開こうとして、エラーになる）
    func reopenStoreIfNeeded() -> Bool {
        dispatchPrecondition(condition: .onQueue(.main))
        // 一度も開いていなければ、isStoreAvailable がここで開く（開けなければ、続けてもう一度開こうとする）
        if isStoreAvailable { return true }
        // isStoreAvailable と同じく、同期で開くので、ここで値が決まっている
        loadStores(of: persistentContainer)
        return isStoreLoaded
    }

    /// View Context（メインスレッド用）。ストア未読み込み時は nil を返す。
    var viewContext: NSManagedObjectContext? {
        dispatchPrecondition(condition: .onQueue(.main))
        // persistentContainer へのアクセスで lazy 初期化 → loadPersistentStores → isStoreLoaded = true
        let container = persistentContainer
        guard isStoreLoaded else {
            logger.warning("Store not loaded — skipping operation")
            return nil
        }
        return container.viewContext
    }

    /// Background Context（バックグラウンド処理用）
    func newBackgroundContext() -> NSManagedObjectContext {
        return persistentContainer.newBackgroundContext()
    }

    // MARK: - CRUD Operations

    /// 新しいレコードを作成
    /// - Parameters:
    ///   - storeName: 店舗名
    ///   - ramenType: ラーメンの種類
    ///   - visitDate: 訪問日
    ///   - cost: 費用（オプション）
    ///   - rating: 評価（オプション、0-5）
    ///   - comment: コメント（オプション）
    ///   - photo: 写真データ（オプション）
    ///   - isFavorite: お気に入りフラグ（デフォルト: false）
    ///   - visitedShop: 行きたいお店から記録するときの、そのお店。記録と同じ保存で、行きたいお店から消す
    ///     （記録だけが保存されて、お店が残ることがないように、1 回の保存で行う）
    /// - Returns: 作成されたRecord、エラー時はnil
    @discardableResult
    func createRecord(
        storeName: String,
        ramenType: RamenType,
        visitDate: Date,
        cost: Int16 = 0,
        rating: Int16 = 0,
        comment: String? = nil,
        photo: Data? = nil,
        isFavorite: Bool = false,
        prefecture: Prefecture? = nil,
        visitedShop: ShopToVisit? = nil
    ) -> Record? {
        guard let context = viewContext else { return nil }

        if let visitedShop {
            context.delete(visitedShop)
        }
        let record = Record(context: context)
        record.id = UUID()
        record.storeName = storeName
        record.ramenType = ramenType.rawValue
        record.visitDate = visitDate
        record.cost = cost
        record.rating = rating
        record.comment = comment
        record.photo = photo
        record.isFavorite = isFavorite
        record.prefecture = prefecture?.rawValue
        record.createdAt = Date()

        do {
            try context.save()
            return record
        } catch {
            logger.error("Error creating record: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    /// レコードを更新
    /// - Parameters:
    ///   - record: 更新対象のRecord
    ///   - storeName: 店舗名
    ///   - ramenType: ラーメンの種類
    ///   - visitDate: 訪問日
    ///   - cost: 費用
    ///   - rating: 評価
    ///   - comment: コメント
    ///   - photo: 写真データ
    ///   - isFavorite: お気に入りフラグ
    /// - Returns: 成功時true、失敗時false
    @discardableResult
    func updateRecord(
        _ record: Record,
        storeName: String,
        ramenType: RamenType,
        visitDate: Date,
        cost: Int16,
        rating: Int16,
        comment: String?,
        photo: Data?,
        isFavorite: Bool,
        prefecture: Prefecture? = nil
    ) -> Bool {
        record.storeName = storeName
        record.ramenType = ramenType.rawValue
        record.visitDate = visitDate
        record.cost = cost
        record.rating = rating
        record.comment = comment
        record.photo = photo
        record.isFavorite = isFavorite
        record.prefecture = prefecture?.rawValue

        return saveContext()
    }

    /// レコードを削除
    /// - Parameter record: 削除対象のRecord
    /// - Returns: 成功時true、失敗時false
    @discardableResult
    func deleteRecord(_ record: Record) -> Bool {
        guard let context = viewContext else { return false }
        context.delete(record)
        return saveContext()
    }

    /// お気に入り状態を切り替え
    /// - Parameter record: 対象のRecord
    /// - Returns: 成功時true、失敗時false
    @discardableResult
    func toggleFavorite(_ record: Record) -> Bool {
        record.isFavorite.toggle()
        return saveContext()
    }

    /// 全てのレコードを取得
    /// - Parameter sortDescriptors: ソート条件（デフォルト: RecordSort.newestFirst）
    /// - Returns: Recordの配列、エラー時は空配列
    func fetchAllRecords(sortDescriptors: [NSSortDescriptor]? = nil) -> [Record] {
        let request: NSFetchRequest<Record> = Record.fetchRequest()
        request.sortDescriptors = sortDescriptors ?? RecordSort.newestFirst

        do {
            return try viewContext?.fetch(request) ?? []
        } catch {
            logger.error("Error fetching records: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }

    /// お気に入りのレコードを取得
    /// - Parameter sortDescriptors: ソート条件（デフォルト: RecordSort.newestFirst）
    /// - Returns: お気に入りのRecordの配列
    func fetchFavoriteRecords(sortDescriptors: [NSSortDescriptor]? = nil) -> [Record] {
        let request: NSFetchRequest<Record> = Record.fetchRequest()
        request.predicate = NSPredicate(format: "isFavorite == true")
        request.sortDescriptors = sortDescriptors ?? RecordSort.newestFirst

        do {
            return try viewContext?.fetch(request) ?? []
        } catch {
            logger.error("Error fetching favorite records: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }

    /// 検索条件でレコードを取得
    /// - Parameters:
    ///   - searchText: 店舗名での検索文字列（部分一致）
    ///   - ramenTypes: フィルターするラーメンの種類（nilの場合は全種類）
    ///   - sortDescriptors: ソート条件（デフォルト: RecordSort.newestFirst）
    /// - Returns: 検索条件に一致するRecordの配列
    func searchRecords(
        searchText: String? = nil,
        ramenTypes: [RamenType]? = nil,
        sortDescriptors: [NSSortDescriptor]? = nil
    ) -> [Record] {
        let request: NSFetchRequest<Record> = Record.fetchRequest()

        var predicates: [NSPredicate] = []

        // 店舗名検索
        if let searchText = searchText, !searchText.isEmpty {
            predicates.append(NSPredicate(format: "storeName CONTAINS[cd] %@", searchText))
        }

        // ラーメン種類フィルター
        if let ramenTypes = ramenTypes, !ramenTypes.isEmpty {
            let typeStrings = ramenTypes.map { $0.rawValue }
            predicates.append(NSPredicate(format: "ramenType IN %@", typeStrings))
        }

        // 複数の条件を結合
        if !predicates.isEmpty {
            request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        }

        request.sortDescriptors = sortDescriptors ?? RecordSort.newestFirst

        do {
            return try viewContext?.fetch(request) ?? []
        } catch {
            logger.error("Error searching records: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }

    /// 記録済みの都道府県一覧を取得（軽量フェッチ）
    func fetchDistinctPrefectures() -> [String] {
        let request = NSFetchRequest<NSDictionary>(entityName: "Record")
        request.resultType = .dictionaryResultType
        request.propertiesToFetch = ["prefecture"]
        request.returnsDistinctResults = true
        request.predicate = NSPredicate(format: "prefecture != nil")

        do {
            let results = try viewContext?.fetch(request) ?? []
            return results.compactMap { $0["prefecture"] as? String }
        } catch {
            logger.error("Error fetching distinct prefectures: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }

    /// 記録済みのラーメンの種類一覧を取得（軽量フェッチ）。RamenType の定義順に並べる
    func fetchRegisteredRamenTypes() -> [RamenType] {
        let request = NSFetchRequest<NSDictionary>(entityName: "Record")
        request.resultType = .dictionaryResultType
        request.propertiesToFetch = ["ramenType"]
        request.returnsDistinctResults = true

        do {
            let results = try viewContext?.fetch(request) ?? []
            let registered = Set(results.compactMap { ($0["ramenType"] as? String).flatMap(RamenType.init(rawValue:)) })
            return RamenType.allCases.filter { registered.contains($0) }
        } catch {
            logger.error("Error fetching registered ramen types: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }

    // MARK: - 行きたいお店

    /// 行きたいお店を作る
    /// - Parameter storeName: 店名。前後の空白の除去と長さの確認は、呼ぶ側（ShopToVisitListViewModel）が行う
    /// - Returns: 作った行きたいお店。ストアを開けていないときや、保存できなかったときは nil
    @discardableResult
    func createShopToVisit(storeName: String) -> ShopToVisit? {
        guard let context = viewContext else { return nil }

        let shop = ShopToVisit(context: context)
        shop.id = UUID()
        shop.storeName = storeName
        shop.createdAt = Date()

        do {
            try context.save()
            return shop
        } catch {
            logger.error("Error creating shop to visit: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    /// 行きたいお店の店名を変える
    /// - Returns: 保存できたら true
    @discardableResult
    func updateShopToVisit(_ shop: ShopToVisit, storeName: String) -> Bool {
        shop.storeName = storeName
        return saveContext()
    }

    /// 行きたいお店を消す
    /// - Returns: 保存できたら true
    @discardableResult
    func deleteShopToVisit(_ shop: ShopToVisit) -> Bool {
        guard let context = viewContext else { return false }
        context.delete(shop)
        return saveContext()
    }

    // MARK: - Helper Methods

    /// 未保存の変更があれば保存する（バックグラウンド移行時など外部から呼ぶ用）
    func saveIfNeeded() {
        dispatchPrecondition(condition: .onQueue(.main))
        guard isStoreLoaded else { return }
        let context = persistentContainer.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                logger.error("Error saving on background: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    /// コンテキストを保存
    /// - Returns: 成功時true、失敗時false
    @discardableResult
    private func saveContext() -> Bool {
        guard let context = viewContext else { return false }

        if context.hasChanges {
            do {
                try context.save()
                return true
            } catch {
                logger.error("Error saving context: \(error.localizedDescription, privacy: .public)")
                return false
            }
        }

        return true
    }
}
