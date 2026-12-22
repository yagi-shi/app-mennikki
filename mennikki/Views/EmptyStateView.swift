//
//  EmptyStateView.swift
//  mennikki
//

import SwiftUI

/// 一覧に出すものがないときの表示（アイコン、見出し、説明）。記録一覧、お気に入り一覧、行きたいお店の一覧で使う。
/// 画面の上下のバーにかかわらず、画面の真ん中より少し上に出す
struct EmptyStateView: View {

    /// SF Symbols の名前
    let iconName: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: Layout.spacing) {
            Image(systemName: iconName)
                .font(.system(size: Layout.iconSize))
                .foregroundStyle(Color.appSecondaryText)
            Text(title)
                .font(.appEmptyStateTitle)
                .foregroundStyle(Color.appText)
                .lineLimit(1)
            Text(subtitle)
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

    private enum Layout {
        // SF Symbols のアイコンの大きさ。移行前の UIKit の画面と同じく、「テキストサイズ」の設定では変えない
        static let iconSize: CGFloat = 80
        static let spacing: CGFloat = 16
        static let horizontalPadding: CGFloat = 32
        /// 画面の真ん中から、上にずらす距離
        static let verticalOffset: CGFloat = -50
    }
}
