//
//  RecordCardView.swift
//  mennikki
//

import SwiftUI

/// 一覧の記録のカード
/// - 上部: 写真か、種類の色の背景
/// - 下部: 白い背景に、店名、種類のタグ、評価の星
///
/// 押したときの沈み込みと影は、カードを入れるボタン（PushDownButtonStyle）が受け持つ
struct RecordCardView: View {

    let content: RecordCardContent

    /// 写真の縮小版。キャッシュにあれば最初から出し、なければ、メインスレッドの外で作ってから入れる
    @State private var thumbnail: UIImage?
    @Environment(\.displayScale) private var displayScale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(content: RecordCardContent) {
        self.content = content
        // スクロールで出し直したカードで、写真の前に種類の色の背景が一瞬見えないように、キャッシュにあれば最初から出す
        _thumbnail = State(initialValue: RecordThumbnail.cachedImage(for: content.recordID))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            photoArea
            infoArea
        }
        .background(Color.appCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Layout.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Layout.cornerRadius)
                .strokeBorder(Color.appCardBorder, lineWidth: Layout.borderWidth)
        }
        .overlay(alignment: .topTrailing) {
            if content.isFavorite {
                favoriteBadge
            }
        }
        // 写真を差し替えたときは、記録の写真のデータが変わるので、縮小版を作り直す
        .task(id: content.photoData) {
            await loadThumbnail()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(content.accessibilityLabel)
        .accessibilityHint("ダブルタップして詳細を表示")
    }

    // MARK: - 写真の欄

    private var typeColor: Color {
        Color.colorForRamenType(content.ramenType)
    }

    /// 写真か、種類の色の背景。高さは、カードの幅に合わせて決める（店名などの文字の大きさでは変えない）
    private var photoArea: some View {
        Color.clear
            .aspectRatio(1 / Layout.photoAreaHeightRatio, contentMode: .fit)
            .overlay {
                if let thumbnail {
                    photo(thumbnail)
                } else {
                    placeholder
                }
            }
            .clipped()
    }

    /// 写真。下側を少し暗くするグラデーションを重ねる
    private func photo(_ image: UIImage) -> some View {
        Color.black
            .overlay {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
            .overlay {
                LinearGradient(
                    colors: [.clear, Color.black.opacity(Layout.photoShadeOpacity)],
                    startPoint: UnitPoint(x: 0.5, y: Layout.photoShadeStartY),
                    endPoint: .bottom
                )
            }
    }

    private var placeholder: some View {
        typeColor
            .overlay {
                Image(systemName: "fork.knife")
                    .font(.system(size: Layout.placeholderIconSize, weight: .light))
                    .foregroundStyle(Color.white.opacity(Layout.placeholderIconOpacity))
            }
    }

    private func loadThumbnail() async {
        guard let photoData = content.photoData else {
            thumbnail = nil
            return
        }
        if let cachedImage = RecordThumbnail.cachedImage(for: content.recordID) {
            thumbnail = cachedImage
            return
        }

        // 写真を差し替えたときは、作り終わるまで種類の色の背景に戻す
        thumbnail = nil
        let image = await RecordThumbnail.image(for: content.recordID, photoData: photoData, displayScale: displayScale)
        // 作っている間に写真が変わったときは、古い写真を出さない
        guard !Task.isCancelled else { return }
        thumbnail = image
    }

    private var favoriteBadge: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: Layout.favoriteIconSize, weight: .bold))
            .foregroundStyle(Color.white)
            .frame(width: Layout.favoriteBadgeSize, height: Layout.favoriteBadgeSize)
            .background(Color.appPrimary, in: Circle())
            .padding(Layout.favoriteBadgeMargin)
    }

    // MARK: - 情報の欄

    private var infoArea: some View {
        VStack(alignment: .leading, spacing: Layout.storeNameToTagSpacing) {
            storeName
            typeTagAndRating
        }
        .padding(Layout.infoAreaPadding)
    }

    /// 店名。どのカードも同じ高さにするため、店名の文字や長さにかかわらず、1 行分の高さを空ける。
    /// 日本語は別の書体で描かれて行の高さが変わるため、日本語と英字を含む見本の文字で高さを決める
    private var storeName: some View {
        Text(Layout.storeNameHeightSample)
            .font(.appStoreName)
            .lineLimit(1)
            .hidden()
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .leading) {
                // 入りきらない分は、末尾を「…」で省略する
                Text(content.storeName)
                    .font(.appStoreName)
                    .foregroundStyle(Color.appText)
                    .lineLimit(1)
            }
    }

    /// 種類のタグと評価の星。文字がとても大きいときは、星が切れないように、タグの下に星を並べる
    private var typeTagAndRating: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Layout.tagToStarsSpacing))
            : AnyLayout(HStackLayout(spacing: Layout.tagToStarsSpacing))
        return layout {
            typeTag
            starRating
        }
    }

    private var typeTag: some View {
        Text(content.ramenType.rawValue)
            .font(.appTag)
            .foregroundStyle(Color.white)
            .padding(.vertical, Layout.tagVerticalPadding)
            .padding(.horizontal, Layout.tagHorizontalPadding)
            .background(typeColor, in: RoundedRectangle(cornerRadius: Layout.tagCornerRadius))
    }

    /// 読むだけの星。評価がないときは星を出さないが、どのカードも同じ高さにするため、星の場所は空けておく
    private var starRating: some View {
        HStack(spacing: Layout.starSpacing) {
            ForEach(1...Layout.maxRating, id: \.self) { star in
                let isFilled = star <= (content.ratingToShow ?? 0)
                Image(systemName: isFilled ? "star.fill" : "star")
                    .font(.system(size: Layout.starSize, weight: .bold))
                    .foregroundStyle(isFilled ? Color.appSuccess : Color.appCardEmptyStar)
                    .frame(width: Layout.starFrameSize, height: Layout.starFrameSize)
            }
        }
        .opacity(content.ratingToShow == nil ? 0 : 1)
    }

    private enum Layout {
        static let cornerRadius: CGFloat = 16
        static let borderWidth: CGFloat = 2

        /// 写真の欄の高さの、カードの幅に対する比率
        static let photoAreaHeightRatio: CGFloat = 0.6
        /// 写真の下側を暗くするグラデーション。写真の上から 40% の位置から、下端に向けて暗くする
        static let photoShadeStartY: CGFloat = 0.4
        static let photoShadeOpacity: CGFloat = 0.18
        static let placeholderIconOpacity: CGFloat = 0.6

        // SF Symbols のアイコンの大きさ。今の UIKit の画面と同じく、「テキストサイズ」の設定では変えない
        /// UIKit の画面は、40pt の記号を 52pt の枠に合わせて引き伸ばして出していた。画像で比べて、同じ大きさに見える値にした
        static let placeholderIconSize: CGFloat = 44
        static let favoriteIconSize: CGFloat = 10
        static let starSize: CGFloat = 9

        static let favoriteBadgeSize: CGFloat = 24
        static let favoriteBadgeMargin: CGFloat = 8

        static let infoAreaPadding: CGFloat = 10
        static let storeNameToTagSpacing: CGFloat = 6
        /// 店名の欄の高さを決める見本の文字
        static let storeNameHeightSample = "ラーメンAg"

        static let tagVerticalPadding: CGFloat = 3
        static let tagHorizontalPadding: CGFloat = 7
        static let tagCornerRadius: CGFloat = 8
        static let tagToStarsSpacing: CGFloat = 5

        static let maxRating = 5
        static let starSpacing: CGFloat = 1
        static let starFrameSize: CGFloat = 10
    }
}
