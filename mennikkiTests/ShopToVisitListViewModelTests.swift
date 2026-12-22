//
//  ShopToVisitListViewModelTests.swift
//  mennikkiTests
//

import Testing
import Foundation
import CoreData
@testable import mennikki

/// ShopToVisitListViewModel のテスト。行きたいお店の一覧、追加、店名の変更、店名を入れるシートの開け閉め、削除を確かめる。
/// インメモリのストアを使い、端末上の実データには書き込まない
@MainActor
struct ShopToVisitListViewModelTests {

    // MARK: - 一覧

    @Test("行きたいお店を足すと、新しく足したものが一覧の先頭に出る")
    func addedShopAppearsFirst() {
        let viewModel = makeLoadedViewModel()

        #expect(viewModel.add(storeName: "麺屋 鈴木") == .saved)
        #expect(viewModel.add(storeName: "中華そば 山田") == .saved)

        #expect(storeNames(of: viewModel) == ["中華そば 山田", "麺屋 鈴木"])
    }

    @Test("読み込むと、保存してある行きたいお店が、作った日時の新しい順に出る")
    func loadShowsSavedShopsNewestFirst() throws {
        let manager = CoreDataManager(inMemory: true)
        try #require(manager.createShopToVisit(storeName: "1 軒目") != nil)
        try #require(manager.createShopToVisit(storeName: "2 軒目") != nil)
        let viewModel = ShopToVisitListViewModel(dataManager: manager)

        viewModel.load()

        #expect(storeNames(of: viewModel) == ["2 軒目", "1 軒目"])
    }

    // MARK: - 追加

    @Test("店名の前後の空白を除いて保存する")
    func addTrimsStoreName() {
        let viewModel = makeLoadedViewModel()

        #expect(viewModel.add(storeName: "  麺屋 鈴木 \n") == .saved)

        #expect(storeNames(of: viewModel) == ["麺屋 鈴木"])
    }

    @Test("店名が空か、空白だけのときは、保存せずに、空のエラーを返す")
    func addBlankStoreNameIsError() {
        let viewModel = makeLoadedViewModel()

        #expect(viewModel.add(storeName: "") == .invalid(.empty))
        #expect(viewModel.add(storeName: "   ") == .invalid(.empty))

        #expect(viewModel.shops.isEmpty)
    }

    @Test("店名は 100 文字まで保存し、101 文字なら保存せずに、長すぎるエラーを返す")
    func addStoreNameLengthLimit() {
        let viewModel = makeLoadedViewModel()
        let maxLengthName = String(repeating: "あ", count: 100)

        #expect(viewModel.add(storeName: maxLengthName) == .saved)
        #expect(viewModel.add(storeName: maxLengthName + "い") == .invalid(.tooLong))

        #expect(storeNames(of: viewModel) == [maxLengthName])
    }

    @Test("ストアを開けなかったときは、保存できなかったことを返す")
    func addFailsWhenStoreIsNotAvailable() throws {
        let storeURL = try TemporaryStore.makeBrokenFile()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let viewModel = ShopToVisitListViewModel(dataManager: CoreDataManager(inMemory: false, storeURL: storeURL))
        viewModel.load()

        #expect(viewModel.add(storeName: "麺屋 鈴木") == .failed)
        #expect(viewModel.shops.isEmpty)
    }

    @Test("エラーの文言は、記録の店舗名のエラーと同じ")
    func errorMessagesAreSameAsRecordStoreName() {
        #expect(ShopToVisitListViewModel.StoreNameError.empty.message == AddRecordViewModel.ValidationError.storeNameEmpty.message)
        #expect(ShopToVisitListViewModel.StoreNameError.tooLong.message == AddRecordViewModel.ValidationError.storeNameTooLong.message)
    }

    // MARK: - 店名の変更

    @Test("店名を変えると、前後の空白を除いた店名に変わる")
    func renameChangesStoreName() throws {
        let viewModel = makeLoadedViewModel()
        try #require(viewModel.add(storeName: "麺屋 鈴木") == .saved)
        let shop = try #require(viewModel.shops.first)

        #expect(viewModel.rename(shop, to: " 麺屋 佐藤 ") == .saved)

        #expect(storeNames(of: viewModel) == ["麺屋 佐藤"])
    }

    @Test("店名を空白だけや 101 文字に変えようとしても、エラーを返し、店名は変わらない")
    func renameWithInvalidStoreNameKeepsStoreName() throws {
        let viewModel = makeLoadedViewModel()
        try #require(viewModel.add(storeName: "麺屋 鈴木") == .saved)
        let shop = try #require(viewModel.shops.first)

        #expect(viewModel.rename(shop, to: "   ") == .invalid(.empty))
        #expect(viewModel.rename(shop, to: String(repeating: "あ", count: 101)) == .invalid(.tooLong))

        #expect(storeNames(of: viewModel) == ["麺屋 鈴木"])
    }

    // MARK: - 店名を入れるシート

    @Test("＋を押すと追加のシートを開き、店名を押すと、今の店名を入れて、店名を直すシートを開く")
    func startingOpensNameSheet() throws {
        let viewModel = makeLoadedViewModel()
        viewModel.startAdding()
        #expect(viewModel.nameSheet == .add)
        viewModel.nameSheet = nil

        try #require(viewModel.add(storeName: "麺屋 鈴木") == .saved)
        let shop = try #require(viewModel.shops.first)
        viewModel.startRenaming(shop)

        #expect(viewModel.nameSheet == .rename(shop))
        #expect(viewModel.renamedStoreNameText == "麺屋 鈴木")
    }

    @Test("追加のシートを開いている間に、店名が押されても、店名を直すシートに切り替えない")
    func startingRenameWhileAddSheetOpenKeepsAddSheet() throws {
        let viewModel = makeLoadedViewModel()
        try #require(viewModel.add(storeName: "麺屋 鈴木") == .saved)
        let shop = try #require(viewModel.shops.first)
        viewModel.startAdding()

        viewModel.startRenaming(shop)

        #expect(viewModel.nameSheet == .add)
        #expect(viewModel.renamedStoreNameText == "")
    }

    @Test("店名を直すシートを開いている間に、＋が押されても、追加のシートに切り替えない")
    func startingAddWhileRenameSheetOpenKeepsRenameSheet() throws {
        let viewModel = makeLoadedViewModel()
        try #require(viewModel.add(storeName: "麺屋 鈴木") == .saved)
        let shop = try #require(viewModel.shops.first)
        viewModel.startRenaming(shop)

        viewModel.startAdding()

        #expect(viewModel.nameSheet == .rename(shop))
    }

    @Test("追加のシートで追加できたら、シートを閉じる。入れた文字は、閉じ終わってから消す（閉じる途中に、欄が空に見えないように）")
    func savingAddSheetClosesSheetAndClearsTextAfterDismiss() {
        let viewModel = makeLoadedViewModel()
        viewModel.startAdding()
        viewModel.newStoreNameText = "麺屋 鈴木"

        #expect(viewModel.saveNameSheet() == .saved)

        #expect(storeNames(of: viewModel) == ["麺屋 鈴木"])
        #expect(viewModel.nameSheet == nil)
        #expect(viewModel.newStoreNameText == "麺屋 鈴木")

        viewModel.nameSheetDidDismiss()
        #expect(viewModel.newStoreNameText == "")
    }

    @Test("追加のシートで、店名が決まりに合わないときは、シートを開いたまま、入れた文字を残す")
    func invalidAddSheetKeepsSheetAndText() {
        let viewModel = makeLoadedViewModel()
        let tooLongStoreName = String(repeating: "麺", count: 101)
        viewModel.startAdding()
        viewModel.newStoreNameText = tooLongStoreName

        #expect(viewModel.saveNameSheet() == .invalid(.tooLong))

        #expect(viewModel.nameSheet == .add)
        #expect(viewModel.newStoreNameText == tooLongStoreName)
        #expect(viewModel.shops.isEmpty)
    }

    @Test("追加のシートをキャンセルで閉じたときは、入れた文字を残し、次に開いたときに使う")
    func cancellingAddSheetKeepsText() {
        let viewModel = makeLoadedViewModel()
        viewModel.startAdding()
        viewModel.newStoreNameText = "麺屋 鈴木"

        // キャンセルのボタンと、シートを下に動かして閉じたときは、画面が nameSheet を nil にする
        viewModel.nameSheet = nil
        viewModel.nameSheetDidDismiss()
        viewModel.startAdding()

        #expect(viewModel.nameSheet == .add)
        #expect(viewModel.newStoreNameText == "麺屋 鈴木")
        #expect(viewModel.shops.isEmpty)
    }

    @Test("追加できて閉じたあと、次に開いて入れた文字は、キャンセルで閉じても残す")
    func cancellingAfterSuccessfulAddKeepsText() throws {
        let viewModel = makeLoadedViewModel()
        viewModel.startAdding()
        viewModel.newStoreNameText = "麺屋 鈴木"
        try #require(viewModel.saveNameSheet() == .saved)
        viewModel.nameSheetDidDismiss()

        viewModel.startAdding()
        viewModel.newStoreNameText = "中華そば 山田"
        viewModel.nameSheet = nil
        viewModel.nameSheetDidDismiss()

        #expect(viewModel.newStoreNameText == "中華そば 山田")
    }

    @Test("シートで保存できなかったときは（ストアを開けなかったときなど）、シートを開いたまま、入れた文字を残す")
    func failedSaveKeepsSheetAndText() throws {
        let storeURL = try TemporaryStore.makeBrokenFile()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let viewModel = ShopToVisitListViewModel(dataManager: CoreDataManager(inMemory: false, storeURL: storeURL))
        viewModel.load()
        viewModel.startAdding()
        viewModel.newStoreNameText = "麺屋 鈴木"

        #expect(viewModel.saveNameSheet() == .failed)

        #expect(viewModel.nameSheet == .add)
        #expect(viewModel.newStoreNameText == "麺屋 鈴木")
    }

    @Test("店名を直すシートで保存できたら、店名が変わり、シートを閉じる。追加のシートの文字は変わらない")
    func savingRenameSheetRenamesAndClosesSheet() throws {
        let viewModel = makeLoadedViewModel()
        try #require(viewModel.add(storeName: "麺屋 鈴木") == .saved)
        let shop = try #require(viewModel.shops.first)
        viewModel.newStoreNameText = "追加しかけの店"
        viewModel.startRenaming(shop)
        viewModel.renamedStoreNameText = "麺屋 鈴木 本店"

        #expect(viewModel.saveNameSheet() == .saved)
        viewModel.nameSheetDidDismiss()

        #expect(storeNames(of: viewModel) == ["麺屋 鈴木 本店"])
        #expect(viewModel.nameSheet == nil)
        #expect(viewModel.newStoreNameText == "追加しかけの店")
    }

    @Test("シートを閉じたあとに、保存のボタンがもう一度届いても（閉じる途中に押したとき）、何もしない")
    func savingAfterSheetClosedDoesNothing() {
        let viewModel = makeLoadedViewModel()
        viewModel.startAdding()
        viewModel.newStoreNameText = "麺屋 鈴木"
        #expect(viewModel.saveNameSheet() == .saved)

        #expect(viewModel.saveNameSheet() == nil)

        #expect(storeNames(of: viewModel) == ["麺屋 鈴木"])
    }

    // MARK: - 削除

    @Test("消すと（スワイプの削除と「記録せずに消す」）、そのお店だけが一覧から消える")
    func deleteRemovesOnlyThatShop() throws {
        let viewModel = makeLoadedViewModel()
        try #require(viewModel.add(storeName: "消す店") == .saved)
        try #require(viewModel.add(storeName: "残す店") == .saved)
        let shopToDelete = try #require(viewModel.shops.first { $0.storeName == "消す店" })

        #expect(viewModel.delete(shopToDelete))

        #expect(storeNames(of: viewModel) == ["残す店"])
    }

    // MARK: - 記録への影響

    @Test("行きたいお店を足したり、店名を変えたり、消したりしても、記録の一覧とお気に入りの記録は変わらない")
    func shopChangesDoNotAffectRecords() throws {
        let manager = CoreDataManager(inMemory: true)
        try #require(manager.createRecord(storeName: "記録の店", ramenType: .shoyu, visitDate: Date(), isFavorite: true) != nil)
        let recordList = RecordListViewModel(scope: .allRecords, dataManager: manager)
        recordList.load()
        let favoriteList = RecordListViewModel(scope: .favoritesOnly, dataManager: manager)
        favoriteList.load()
        let viewModel = ShopToVisitListViewModel(dataManager: manager)
        viewModel.load()

        try #require(viewModel.add(storeName: "麺屋 鈴木") == .saved)
        let shop = try #require(viewModel.shops.first)
        try #require(viewModel.rename(shop, to: "麺屋 佐藤") == .saved)
        try #require(viewModel.delete(shop))

        #expect(recordList.records.map(\.storeName) == ["記録の店"])
        #expect(favoriteList.records.map(\.storeName) == ["記録の店"])
    }

    // MARK: - Helper Methods

    /// 新しいインメモリのストアで、読み込みを済ませた ViewModel
    private func makeLoadedViewModel() -> ShopToVisitListViewModel {
        let viewModel = ShopToVisitListViewModel(dataManager: CoreDataManager(inMemory: true))
        viewModel.load()
        return viewModel
    }

    private func storeNames(of viewModel: ShopToVisitListViewModel) -> [String] {
        viewModel.shops.compactMap(\.storeName)
    }
}
