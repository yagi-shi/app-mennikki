//
//  RecordTabNavigationTests.swift
//  mennikkiTests
//

import Testing
import Foundation
import CoreData
@testable import mennikki

/// RecordTabNavigation のテスト。カードやボタンをすばやく 2 回押しても、画面を 1 つだけ開くことと、
/// 登録・編集画面を閉じたあとにすること（詳細画面の読み直し、ストア評価）を確かめる。
/// 記録はインメモリのストアに作り、端末上の実データには書き込まない
@MainActor
struct RecordTabNavigationTests {

    // MARK: - 詳細画面

    @Test("カードを押すと、その記録の詳細画面へ進む")
    func showDetailOpensRecord() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try makeRecord(in: manager)
        let navigation = RecordTabNavigation()

        navigation.showDetail(of: record)

        #expect(navigation.path == [record.objectID])
    }

    @Test("詳細画面へ進んでいる途中に、もう一度進む指示を受けても、開く画面は 1 つのまま")
    func showDetailTwiceOpensOneScreen() throws {
        let manager = CoreDataManager(inMemory: true)
        let firstRecord = try makeRecord(in: manager, storeName: "1 軒目")
        let secondRecord = try makeRecord(in: manager, storeName: "2 軒目")
        let navigation = RecordTabNavigation()

        navigation.showDetail(of: firstRecord)
        navigation.showDetail(of: firstRecord)
        navigation.showDetail(of: secondRecord)

        #expect(navigation.path == [firstRecord.objectID])
    }

    @Test("詳細画面を閉じると、一覧に戻り、また詳細画面へ進める")
    func closeDetailReturnsToList() throws {
        let manager = CoreDataManager(inMemory: true)
        let firstRecord = try makeRecord(in: manager, storeName: "1 軒目")
        let secondRecord = try makeRecord(in: manager, storeName: "2 軒目")
        let navigation = RecordTabNavigation()
        navigation.showDetail(of: firstRecord)

        navigation.closeDetail()
        #expect(navigation.path.isEmpty)

        navigation.showDetail(of: secondRecord)
        #expect(navigation.path == [secondRecord.objectID])
    }

    // MARK: - 登録・編集画面

    @Test("＋ボタンを押すと、新規記録の画面を開く")
    func showNewRecordEditorOpensNewRecord() {
        let navigation = RecordTabNavigation()

        navigation.showNewRecordEditor()

        #expect(navigation.editor == .newRecord)
    }

    @Test("登録・編集画面を開いている途中に、もう一度開く指示を受けても、開き直さない")
    func showEditorWhileOpenKeepsCurrentEditor() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try makeRecord(in: manager)
        let navigation = RecordTabNavigation()

        navigation.showEditor(for: record)
        navigation.showEditor(for: record)
        navigation.showNewRecordEditor()

        #expect(navigation.editor == .edit(record))
    }

    @Test("新規記録の画面を開いている途中に、編集の画面を開く指示を受けても、開き直さない")
    func showEditorWhileNewRecordOpenKeepsNewRecord() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try makeRecord(in: manager)
        let navigation = RecordTabNavigation()

        navigation.showNewRecordEditor()
        navigation.showEditor(for: record)

        #expect(navigation.editor == .newRecord)
    }

    @Test("登録・編集画面を閉じたあとは、また開ける")
    func showEditorAfterClosingOpensAgain() throws {
        let manager = CoreDataManager(inMemory: true)
        let record = try makeRecord(in: manager)
        let navigation = RecordTabNavigation()
        navigation.showNewRecordEditor()

        navigation.closeEditor()
        #expect(navigation.editor == nil)

        navigation.showEditor(for: record)
        #expect(navigation.editor == .edit(record))
    }

    // MARK: - 登録・編集画面を閉じたあと

    @Test("保存して閉じ、記録の総数が節目になったときは、閉じ終わったあとにストア評価を頼む")
    func closingAfterSavingAtMilestoneRequestsReview() {
        let navigation = RecordTabNavigation()
        navigation.showNewRecordEditor()

        navigation.closeEditorAfterSaving(requestingReview: true)

        #expect(navigation.editor == nil)
        #expect(navigation.editorDidClose())
    }

    @Test("保存して閉じても、記録の総数が節目でなければ、ストア評価を頼まない")
    func closingAfterSavingNotAtMilestoneDoesNotRequestReview() {
        let navigation = RecordTabNavigation()
        navigation.showNewRecordEditor()

        navigation.closeEditorAfterSaving(requestingReview: false)

        #expect(navigation.editor == nil)
        #expect(navigation.editorDidClose() == false)
    }

    @Test("ストア評価を頼んだあとに、保存せずに閉じたときは、もう頼まない")
    func closingWithoutSavingAfterReviewDoesNotRequestReviewAgain() {
        let navigation = RecordTabNavigation()
        navigation.showNewRecordEditor()
        navigation.closeEditorAfterSaving(requestingReview: true)
        _ = navigation.editorDidClose()

        navigation.showNewRecordEditor()
        navigation.closeEditor()

        #expect(navigation.editorDidClose() == false)
    }

    @Test("登録・編集画面が閉じ終わるたびに、閉じた回数が増える（詳細画面が、変わった内容を読み直すため）")
    func editorDidCloseCountsClosings() {
        let navigation = RecordTabNavigation()

        navigation.showNewRecordEditor()
        navigation.closeEditor()
        _ = navigation.editorDidClose()
        navigation.showNewRecordEditor()
        navigation.closeEditorAfterSaving(requestingReview: false)
        _ = navigation.editorDidClose()

        #expect(navigation.editorCloseCount == 2)
    }

    // MARK: - Helper Methods

    /// テスト用の記録を作る。店名のほかは、画面の移動に影響しない値にする
    private func makeRecord(in manager: CoreDataManager, storeName: String = "テスト軒") throws -> Record {
        try #require(manager.createRecord(
            storeName: storeName,
            ramenType: .shoyu,
            visitDate: Date(timeIntervalSince1970: 1_700_000_000),
            rating: 3
        ))
    }
}
