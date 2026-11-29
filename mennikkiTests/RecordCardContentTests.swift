//
//  RecordCardContentTests.swift
//  mennikkiTests
//

import Testing
import Foundation
import CoreData
@testable import mennikki

/// RecordCardContent のテスト。記録から、一覧のカードに出す値を作ることを確かめる。
/// 記録の読み書きにはインメモリのストアを使い、端末上の実データには書き込まない
@MainActor
struct RecordCardContentTests {

    @Test("カード用の値で、店名、種類、評価、お気に入りが、記録の値と同じになる")
    func contentMatchesRecord() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try makeRecord(in: manager, storeName: "中華そば 山田", ramenType: .miso, rating: 4, isFavorite: true)

        let content = RecordCardContent(record: record)

        #expect(content.storeName == "中華そば 山田")
        #expect(content.ramenType == .miso)
        #expect(content.ratingToShow == 4)
        #expect(content.isFavorite)
    }

    @Test("評価がない記録は、カードに評価を出さない")
    func recordWithoutRatingShowsNoRating() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try makeRecord(in: manager, rating: 0)

        let content = RecordCardContent(record: record)

        #expect(content.ratingToShow == nil)
    }

    @Test("カード用の値で、知らない種類の記録は、「その他」になる")
    func unknownRamenTypeBecomesOther() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try makeRecord(in: manager)
        record.ramenType = "定義にない種類"

        let content = RecordCardContent(record: record)

        #expect(content.ramenType == .other)
    }

    @Test("カード用の値で、読み上げのラベルが「店名、種類」になる")
    func accessibilityLabelIsStoreNameAndRamenType() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try makeRecord(in: manager, storeName: "中華そば 山田", ramenType: .miso)

        let content = RecordCardContent(record: record)

        #expect(content.accessibilityLabel == "中華そば 山田、味噌")
    }

    // MARK: - ヘルパー

    /// テスト用の記録を作る。引数を省いた項目は、確かめる値に影響しない値にする
    private func makeRecord(
        in manager: CoreDataManager,
        storeName: String = "テスト軒",
        ramenType: RamenType = .shoyu,
        rating: Int16 = 3,
        isFavorite: Bool = false
    ) throws -> Record {
        try #require(manager.createRecord(
            storeName: storeName,
            ramenType: ramenType,
            visitDate: Date(timeIntervalSince1970: 1_700_000_000),
            rating: rating,
            isFavorite: isFavorite
        ))
    }
}
