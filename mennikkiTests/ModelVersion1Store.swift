//
//  ModelVersion1Store.swift
//  mennikkiTests
//

import Foundation
import CoreData
@testable import mennikki

/// データの形の版 1 で作る保存ファイル。版 1 は、行きたいお店を足す前の形で、App Store の 1.1.0 から 1.2.0 のビルド 8 まで使っていた。
/// 形の版を上げたあとも、版 1 で保存した記録を読めることを確かめるために使う
enum ModelVersion1Store {

    enum StoreError: Error {
        /// アプリに、版 1 のモデルが入っていない
        case modelNotFound
        /// 読み込んだモデルに、版 1 にはない行きたいお店の種類がある（版 1 ではないモデルを読んだ）
        case notVersion1
    }

    /// 1 件の記録の、すべての欄の値。版 1 で保存した値と、今の形で開いて読んだ値を比べるのに使う
    struct RecordValues: Hashable {
        var storeName: String
        var ramenType: String
        var visitDate: Date
        var createdAt: Date
        var id: UUID
        var cost: Int16
        var rating: Int16
        var comment: String?
        var prefecture: String?
        var isFavorite: Bool
        var photo: Data?
    }

    /// 版 1 のモデルで保存先を作り、記録を書き込む。書き込んだら、保存先を閉じる
    static func create(at storeURL: URL, records: [RecordValues]) throws {
        let container = NSPersistentContainer(name: "mennikki", managedObjectModel: try loadModel())
        container.persistentStoreDescriptions = [NSPersistentStoreDescription(url: storeURL)]
        var loadError: Error?
        // 保存先は既定で同期で開くので、ここで結果が決まっている
        container.loadPersistentStores { _, error in loadError = error }
        if let loadError { throw loadError }

        let context = container.viewContext
        for values in records {
            let record = NSEntityDescription.insertNewObject(forEntityName: "Record", into: context)
            record.setValue(values.storeName, forKey: "storeName")
            record.setValue(values.ramenType, forKey: "ramenType")
            record.setValue(values.visitDate, forKey: "visitDate")
            record.setValue(values.createdAt, forKey: "createdAt")
            record.setValue(values.id, forKey: "id")
            record.setValue(values.cost, forKey: "cost")
            record.setValue(values.rating, forKey: "rating")
            record.setValue(values.comment, forKey: "comment")
            record.setValue(values.prefecture, forKey: "prefecture")
            record.setValue(values.isFavorite, forKey: "isFavorite")
            record.setValue(values.photo, forKey: "photo")
        }
        try context.save()

        for store in container.persistentStoreCoordinator.persistentStores {
            try container.persistentStoreCoordinator.remove(store)
        }
    }

    /// アプリに入っている、版 1 のモデル。
    /// 記録の型（Record）は、今の版のモデルが使う。2 つのモデルが同じ型を使うと、Core Data が型からモデルを決められなくなるので、
    /// ここでは型を使わず、どの種類も NSManagedObject として扱う（型の名前は、形の版の見分けに使われないので、保存先は版 1 のまま）
    static func loadModel() throws -> NSManagedObjectModel {
        // 版を分けたモデルでは、版ごとのモデルが、版のファイルの名前で mennikki.momd の中に入る。版 1 のファイルは mennikki.xcdatamodel
        guard let url = Bundle(for: CoreDataManager.self).url(forResource: "mennikki", withExtension: "mom", subdirectory: "mennikki.momd"),
              let model = NSManagedObjectModel(contentsOf: url) else {
            throw StoreError.modelNotFound
        }
        guard model.entitiesByName["ShopToVisit"] == nil else {
            throw StoreError.notVersion1
        }
        for entity in model.entities {
            entity.managedObjectClassName = NSStringFromClass(NSManagedObject.self)
        }
        return model
    }
}

extension ModelVersion1Store.RecordValues {

    /// すべての欄に値がある記録。写真は、Core Data がデータベースの外のファイルに分けて保存することがある大きさにする
    static let allFieldsFilled = ModelVersion1Store.RecordValues(
        storeName: "中華そば 山田",
        ramenType: RamenType.shoyu.rawValue,
        visitDate: Date(timeIntervalSince1970: 1_700_000_000),
        createdAt: Date(timeIntervalSince1970: 1_700_000_100),
        id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
        cost: 950,
        rating: 5,
        comment: "また行きたい",
        prefecture: Prefecture.tokyo.rawValue,
        isFavorite: true,
        photo: Data(repeating: 0xAB, count: 300_000)
    )

    /// 必須の欄だけに値がある記録
    static let requiredFieldsOnly = ModelVersion1Store.RecordValues(
        storeName: "らーめん 田中",
        ramenType: RamenType.miso.rawValue,
        visitDate: Date(timeIntervalSince1970: 1_690_000_000),
        createdAt: Date(timeIntervalSince1970: 1_690_000_100),
        id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
        cost: 0,
        rating: 0,
        comment: nil,
        prefecture: nil,
        isFavorite: false,
        photo: nil
    )

    /// 今の形で読んだ記録の、すべての欄の値
    init(_ record: Record) {
        self.init(
            storeName: record.storeName ?? "",
            ramenType: record.ramenType ?? "",
            visitDate: record.visitDate ?? .distantPast,
            createdAt: record.createdAt ?? .distantPast,
            id: record.id ?? UUID(),
            cost: record.cost,
            rating: record.rating,
            comment: record.comment,
            prefecture: record.prefecture,
            isFavorite: record.isFavorite,
            photo: record.photo
        )
    }
}
