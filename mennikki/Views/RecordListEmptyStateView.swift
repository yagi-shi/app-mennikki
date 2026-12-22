//
//  RecordListEmptyStateView.swift
//  mennikki
//

import SwiftUI

/// 一覧に出す記録がないときの表示。記録一覧とお気に入り一覧で使う。
/// 見た目は EmptyStateView が受け持ち、ここでは、空のときの表示の種類ごとのアイコンと文言を決める
struct RecordListEmptyStateView: View {

    let emptyState: RecordListViewModel.EmptyState

    var body: some View {
        let content = Self.content(for: emptyState)
        EmptyStateView(iconName: content.iconName, title: content.title, subtitle: content.subtitle)
    }

    /// 空のときの表示の種類ごとの、アイコン（SF Symbols 名）と文言
    private static func content(
        for emptyState: RecordListViewModel.EmptyState
    ) -> (iconName: String, title: String, subtitle: String) {
        switch emptyState {
        case .noRecords:
            return ("bowl.fill", "まだラーメンの記録がありません", "＋ボタンから最初の記録を追加しましょう！")
        case .noMatchingRecords:
            return ("bowl.fill", "条件に合う記録がありません", "検索やフィルターを解除すると、すべての記録が表示されます")
        case .noFavorites:
            return ("heart.circle", "お気に入りがありません", "気に入ったラーメンを記録してみましょう！")
        }
    }
}
