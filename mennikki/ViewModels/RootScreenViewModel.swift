//
//  RootScreenViewModel.swift
//  mennikki
//

import Foundation
import Observation

/// アプリの入口で出す画面（タブの画面か、データを開けなかったことを知らせる画面か）を持つ。
/// データを開けなかったときは、開き直すたびに確かめ、開けたらタブの画面に変える
@Observable
final class RootScreenViewModel {

    /// 今出している画面
    private(set) var screen: RootScreen

    @ObservationIgnored private let dataManager: CoreDataManager

    /// 作ったときにデータを開き、最初に出す画面を決める
    /// - Parameter dataManager: 保存したデータを開くのに使う。テストで一時フォルダのものを渡せるように、外から受け取る
    init(dataManager: CoreDataManager = .shared) {
        self.dataManager = dataManager
        screen = RootScreen(isStoreAvailable: dataManager.isStoreAvailable)
    }

    /// 知らせる画面を出しているときに限り、データを開き直す。開けたら、タブの画面に変える。
    /// タブの画面を出しているときは何もしない
    func reopenStoreIfNeeded() {
        guard screen == .storeLoadError else { return }
        screen = RootScreen(isStoreAvailable: dataManager.reopenStoreIfNeeded())
    }
}
