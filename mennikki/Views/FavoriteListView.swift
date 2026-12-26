//
//  FavoriteListView.swift
//  mennikki
//

import SwiftUI

/// お気に入り一覧画面。お気に入りの記録のカードの一覧か、お気に入りがないときの表示を出す。
///
/// 記録の取り出しは RecordListViewModel が受け持つ。この画面は、表示だけを行う。
/// 詳細画面へ進むことと、画面が出るたびに記録を読み直すことは、この画面を入れている RecordTabsView が受け持つ
struct FavoriteListView: View {

    let viewModel: RecordListViewModel
    /// 変わるたびに、カードを出し直す（浮かび上がらせ直す）。画面が出るたびに変える
    var revealTrigger = 0
    /// カードを押したとき
    let onSelectRecord: (Record) -> Void

    var body: some View {
        ZStack {
            if !viewModel.records.isEmpty {
                RecordGridView(viewModel: viewModel, revealTrigger: revealTrigger, onSelect: onSelectRecord)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appBackground)
        .overlay {
            if viewModel.records.isEmpty {
                RecordListEmptyStateView(emptyState: viewModel.emptyState)
            }
        }
        .navigationTitle("お気に入り")
        .navigationBarTitleDisplayMode(.inline)
    }
}
