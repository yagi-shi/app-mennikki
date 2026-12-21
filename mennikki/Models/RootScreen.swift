//
//  RootScreen.swift
//  mennikki
//

import Foundation

/// アプリの入口で出す画面。データを開けなかったあとに開き直せたら、タブの画面に変わる（`RootScreenViewModel`）
enum RootScreen: Equatable {
    /// 記録一覧とお気に入りのタブの画面
    case recordTabs
    /// 保存したデータを開けなかったことを知らせる画面。
    /// 記録が 0 件の画面を出すと、利用者が「消えた」と思ってアプリを削除し、本当にデータが消えるおそれがあるため
    case storeLoadError

    /// - Parameter isStoreAvailable: 保存したデータを開けたかどうか（`CoreDataManager.isStoreAvailable`）
    init(isStoreAvailable: Bool) {
        self = isStoreAvailable ? .recordTabs : .storeLoadError
    }
}
