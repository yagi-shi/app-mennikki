//
//  RecordGridView.swift
//  mennikki
//

import SwiftUI
import CoreData

/// 記録のカードを 2 列に並べる一覧。記録一覧とお気に入り一覧で使う。
/// カードの幅は、画面の幅に合わせて決める（iPad で向きや窓の幅を変えたときも、決め直す）。
/// カードが出るときは、少しずつずらして、下から浮かび上がらせる
struct RecordGridView: View {

    /// 記録を読む ViewModel。記録の中身だけが変わったとき（お気に入りの切り替えや編集）も描き直されるように、
    /// 記録の配列ではなく ViewModel を受け取り、この View の中で記録を読む
    let viewModel: RecordListViewModel
    /// いちばん下のカードの下に空ける余白
    var bottomPadding: CGFloat = Layout.gridPadding
    /// 変わるたびに、カードを出し直す（浮かび上がらせ直す）。
    /// 記録が増えたり減ったり、絞り込みが変わったりしたときは、これを変えなくても出し直す
    var revealTrigger = 0
    /// カードを押したとき
    let onSelect: (Record) -> Void

    /// カードを出し直すたびに変える。カードを作り直して、画面に出ているカードも浮かび上がらせ直す
    @State private var revealGeneration = 0
    /// 浮かび上がらせたカード。スクロールで出し直したカードを、もう一度浮かび上がらせないために覚えておく
    @State private var revealedRecordIDs: Set<NSManagedObjectID> = []

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Layout.columns, spacing: Layout.cardSpacing) {
                ForEach(Array(viewModel.records.enumerated()), id: \.element.objectID) { index, record in
                    card(for: record, at: index)
                }
            }
            .id(revealGeneration)
            .padding(.horizontal, Layout.gridHorizontalPadding)
            .padding(.top, Layout.gridPadding)
            .padding(.bottom, bottomPadding)
        }
        .onChange(of: viewModel.records) {
            revealAgain()
        }
        .onChange(of: revealTrigger) {
            revealAgain()
        }
    }

    private func card(for record: Record, at index: Int) -> some View {
        let isRevealed = revealedRecordIDs.contains(record.objectID)
        return Button {
            onSelect(record)
        } label: {
            RecordCardView(content: RecordCardContent(record: record))
        }
        .buttonStyle(PushDownButtonStyle(shadowColor: .appBorder, bouncesOnRelease: false))
        .opacity(isRevealed ? 1 : 0)
        .offset(y: isRevealed ? 0 : Layout.revealOffset)
        .onAppear {
            reveal(record, at: index)
        }
    }

    /// カードを浮かび上がらせる。同時に出るカードは、並びの順に少しずつ遅らせる
    private func reveal(_ record: Record, at index: Int) {
        guard !revealedRecordIDs.contains(record.objectID) else { return }

        let delay = Double(index % Layout.revealStaggerGroupSize) * Layout.revealStaggerDelay
        withAnimation(Layout.revealAnimation.delay(delay)) {
            _ = revealedRecordIDs.insert(record.objectID)
        }
    }

    private func revealAgain() {
        revealedRecordIDs.removeAll()
        revealGeneration += 1
    }

    enum Layout {
        static let columnCount = 2
        static let cardSpacing: CGFloat = 12
        static let columns = Array(repeating: GridItem(.flexible(), spacing: cardSpacing), count: columnCount)
        static let gridHorizontalPadding: CGFloat = 10
        /// 一覧の上と下の余白
        static let gridPadding: CGFloat = 12

        /// 浮かび上がる前に、カードを下にずらしておく距離
        static let revealOffset: CGFloat = 30
        static let revealAnimation = Animation.spring(duration: 0.4, bounce: 0.2)
        /// 同時に出るカードを、何枚ごとに遅らせ直すか（スクロールで出たカードが、長く待たされないように）
        static let revealStaggerGroupSize = 8
        static let revealStaggerDelay: TimeInterval = 0.05
    }
}
