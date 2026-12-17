//
//  MennikkiApp.swift
//  mennikki
//

import SwiftUI

/// アプリの入口。保存したデータを開けたかどうかで、タブの画面か、開けなかったことを知らせる画面を出す
@main
struct MennikkiApp: App {

    /// 最初に出す画面。アプリを開いたときに一度だけ決める
    private let rootScreen = RootScreen(isStoreAvailable: CoreDataManager.shared.isStoreAvailable)

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            switch rootScreen {
            case .recordTabs:
                RecordTabsView()
            case .storeLoadError:
                StoreLoadErrorView()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            // バックグラウンドに移るときに、保存していない変更を保存する
            if newPhase == .background {
                CoreDataManager.shared.saveIfNeeded()
            }
        }
    }
}
