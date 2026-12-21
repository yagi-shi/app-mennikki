//
//  RootScreenViewModelTests.swift
//  mennikkiTests
//

import Testing
import Foundation
@testable import mennikki

/// RootScreenViewModel のテスト。データを開けなかったときに開き直し、開けたらタブの画面に変わることを確かめる。
/// 保存先は一時フォルダに作り、本番の保存先は使わない
@MainActor
struct RootScreenViewModelTests {

    @Test("知らせる画面を出しているときに、開き直して開けると、タブの画面に変わる")
    func reopenSwitchesToRecordTabs() throws {
        let storeURL = try TemporaryStore.makeURL()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        // 一度開いて、保存先のファイルを作っておく
        try #require(CoreDataManager(inMemory: false, storeURL: storeURL).isStoreAvailable)
        try TemporaryStore.setAccessible(false, at: storeURL)
        let viewModel = RootScreenViewModel(dataManager: CoreDataManager(inMemory: false, storeURL: storeURL))
        try #require(viewModel.screen == .storeLoadError)

        try TemporaryStore.setAccessible(true, at: storeURL)
        viewModel.reopenStoreIfNeeded()

        #expect(viewModel.screen == .recordTabs)
    }

    @Test("知らせる画面を出しているときに、開き直しても開けないと、知らせる画面のまま")
    func failedReopenKeepsStoreLoadError() throws {
        let storeURL = try TemporaryStore.makeBrokenFile()
        defer { TemporaryStore.removeDirectory(of: storeURL) }
        let viewModel = RootScreenViewModel(dataManager: CoreDataManager(inMemory: false, storeURL: storeURL))
        try #require(viewModel.screen == .storeLoadError)

        viewModel.reopenStoreIfNeeded()

        #expect(viewModel.screen == .storeLoadError)
    }

    @Test("タブの画面を出しているときに開き直しても、タブの画面のまま")
    func reopenWhileShowingRecordTabsKeepsRecordTabs() throws {
        let viewModel = RootScreenViewModel(dataManager: CoreDataManager(inMemory: true))
        try #require(viewModel.screen == .recordTabs)

        viewModel.reopenStoreIfNeeded()

        #expect(viewModel.screen == .recordTabs)
    }
}
