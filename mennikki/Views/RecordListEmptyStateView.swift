//
//  RecordListEmptyStateView.swift
//  mennikki
//

import SwiftUI

/// 一覧に出す記録がないときの表示（アイコン、見出し、説明）。記録一覧とお気に入り一覧で使う。
/// 画面の上下のバーにかかわらず、画面の真ん中より少し上に出す
struct RecordListEmptyStateView: View {

    let emptyState: RecordListViewModel.EmptyState

    var body: some View {
        let content = Self.content(for: emptyState)
        VStack(spacing: Layout.spacing) {
            Image(systemName: content.iconName)
                .font(.system(size: Layout.iconSize))
                .foregroundStyle(Color.appSecondaryText)
            Text(content.title)
                .font(.appEmptyStateTitle)
                .foregroundStyle(Color.appText)
                .lineLimit(1)
            Text(content.subtitle)
                .font(.appBody)
                .foregroundStyle(Color.appSecondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, Layout.horizontalPadding)
        .offset(y: Layout.verticalOffset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        // 検索欄など、後ろにある部品を押せるようにする
        .allowsHitTesting(false)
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

    private enum Layout {
        // SF Symbols のアイコンの大きさ。移行前の UIKit の画面と同じく、「テキストサイズ」の設定では変えない
        static let iconSize: CGFloat = 80
        static let spacing: CGFloat = 16
        static let horizontalPadding: CGFloat = 32
        /// 画面の真ん中から、上にずらす距離
        static let verticalOffset: CGFloat = -50
    }
}
