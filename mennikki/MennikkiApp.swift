//
//  MennikkiApp.swift
//  mennikki
//

import SwiftUI

/// アプリの入口。保存したデータを開けたかどうかで、タブの画面か、開けなかったことを知らせる画面を出す
@main
struct MennikkiApp: App {

    /// 出す画面。アプリを開いたときにデータを開いて決め、開けなかったときは、開き直せたらタブの画面に変える
    @State private var rootScreenViewModel = RootScreenViewModel()

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                switch rootScreenViewModel.screen {
                case .recordTabs:
                    RecordTabsView()
                case .storeLoadError:
                    StoreLoadErrorView()
                }
            }
            // データの保護（端末のロック中は、ファイルを読めない）が解けたときに、開けなかったデータを開き直す
            .onReceive(
                NotificationCenter.default
                    .publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)
                    // どのスレッドで届くかは資料に書かれていないので、開き直す処理に合わせて、メインスレッドで受ける
                    .receive(on: RunLoop.main)
            ) { _ in
                rootScreenViewModel.reopenStoreIfNeeded()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                // アプリが前に出たときも、開けなかったデータを開き直す。アプリが止まっている間に保護が解けたとき、
                // 保護が解けた知らせがあとで届くとは、資料（Processing queued notifications）に書かれていないため
                rootScreenViewModel.reopenStoreIfNeeded()
            case .background:
                // バックグラウンドに移るときに、保存していない変更を保存する
                CoreDataManager.shared.saveIfNeeded()
            default:
                break
            }
        }
    }
}
