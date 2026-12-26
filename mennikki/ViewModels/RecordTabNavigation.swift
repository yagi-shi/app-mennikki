//
//  RecordTabNavigation.swift
//  mennikki
//

import Foundation
import CoreData
import Observation

/// 1 つのタブ（記録、お気に入り、行きたい）の中の、画面の移動の状態。
/// 詳細画面へ進むこと、登録・編集画面を開いて閉じること、閉じたあとにストア評価を頼むかを受け持つ。画面の部品は扱わない。
/// カードや＋ボタンをすばやく 2 回押しても、画面を 1 つだけ開く
@Observable
final class RecordTabNavigation {

    /// 登録・編集画面で開くもの
    enum Editor: Identifiable, Hashable {
        /// 新しい記録を作る
        case newRecord
        /// 記録を編集する
        case edit(Record)
        /// 行ったお店を、行きたいお店から記録する（新しい記録を作る）
        case newRecordForVisitedShop(ShopToVisit)

        var id: Self { self }
    }

    /// 詳細画面へ進んだ記録の ID（NavigationStack の道のり）。一覧から、詳細画面の 1 段だけ進む
    var path: [NSManagedObjectID] = []
    /// 開いている登録・編集画面。nil なら開いていない
    var editor: Editor?
    /// 登録・編集画面を閉じ始めた回数。詳細画面が、変わった内容を読み直すのに使う。
    /// 閉じ終わってから読み直すと、編集画面が消えたあとに、詳細画面で値が変わる様子が見えてしまう。
    /// 閉じ始めたときに読み直せば、編集画面が下へ動いて詳細画面が見えたときには、もう新しい値になっている
    private(set) var editorClosingCount = 0

    /// 保存して閉じたときに、閉じ終わったあとでストア評価を頼むかどうか
    @ObservationIgnored private var shouldRequestReviewAfterClosing = false

    // MARK: - 詳細画面

    func showDetail(of record: Record) {
        // 進んでいる途中に、カードがもう一度押されても、2 つ目の詳細画面を開かない
        guard path.isEmpty else { return }

        path.append(record.objectID)
    }

    /// 詳細画面を閉じて、一覧に戻る
    func closeDetail() {
        path.removeAll()
    }

    // MARK: - 登録・編集画面

    func showNewRecordEditor() {
        show(.newRecord)
    }

    func showEditor(for record: Record) {
        show(.edit(record))
    }

    /// 行きたいお店のチェックで「記録する」を選んだとき
    func showNewRecordEditor(for visitedShop: ShopToVisit) {
        show(.newRecordForVisitedShop(visitedShop))
    }

    private func show(_ editorToShow: Editor) {
        // 開いている途中に、ボタンがもう一度押されても、開き直さない
        guard editor == nil else { return }

        editor = editorToShow
    }

    /// 保存せずに閉じる
    func closeEditor() {
        editor = nil
        editorClosingCount += 1
    }

    /// 保存できたので閉じる
    /// - Parameter shouldRequestReview: 閉じ終わったあとにストア評価を頼むかどうか（AddRecordViewModel が決める）
    func closeEditorAfterSaving(requestingReview shouldRequestReview: Bool) {
        shouldRequestReviewAfterClosing = shouldRequestReview
        editor = nil
        editorClosingCount += 1
    }

    /// 閉じ終わったあとにストア評価を頼むかを取り出す。取り出したら消すので、次に閉じたときには頼まない。
    /// ストア評価は、機能仕様書のとおり、登録・編集画面が閉じ終わってから頼む
    /// - Returns: 保存して閉じ、頼むと決まっていた（closeEditorAfterSaving(requestingReview: true)）ときだけ true
    func takeReviewRequest() -> Bool {
        let shouldRequestReview = shouldRequestReviewAfterClosing
        shouldRequestReviewAfterClosing = false
        return shouldRequestReview
    }
}
