//
//  ShopNameSheet.swift
//  mennikki
//

import SwiftUI

/// 行きたいお店の店名を入れるシート（追加と、店名の編集で使う）。下から出し、画面の上まで広げる（標準の大きさのシート）
/// - 上: キャンセルのボタンと題
/// - 中央: 店名の入力欄と、保存のボタン（新規記録の画面の保存ボタンと同じ見た目）
///
/// 店名の確かめと保存、保存できたときにシートを閉じることは、ShopToVisitListViewModel が受け持つ。
/// このシートは、入力の受け渡しと、保存しなかったことを知らせる窓だけを受け持つ
struct ShopNameSheet: View {

    /// 「行きたいお店を追加」「店舗名を編集」
    let title: String
    /// 「追加する」「保存する」
    let saveButtonTitle: String
    @Binding var storeName: String
    /// 保存のボタンを押したとき。保存した結果を返す。シートがもう閉じていて、何もしなかったときは nil
    let onSave: () -> ShopToVisitListViewModel.SaveResult?

    @Environment(\.dismiss) private var dismiss
    @FocusState private var isStoreNameFocused: Bool
    @State private var isShowingAlert = false
    @State private var alertContent = AlertContent(title: "", message: "")

    private struct AlertContent {
        let title: String
        let message: String
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: Layout.contentSpacing) {
                storeNameField
                saveButton
                Spacer()
            }
            .padding(Layout.contentPadding)
            .background(Color.appBackground)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.white, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("キャンセル") { dismiss() }
                        // iOS 26 のバーのボタンは、アクセントカラーでは色が付かず黒になるので、ここで色を決める
                        .tint(Color.appPrimary)
                }
            }
            .alert(alertContent.title, isPresented: $isShowingAlert) {
                Button("OK") {}
            } message: {
                Text(alertContent.message)
            }
        }
        // 高さを半分にすると、少し遅れて出るキーボードに押されて、シートが 2 段階で上がるので、標準の大きさ（画面の上まで）のままにする。
        // 下に動かして閉じられることが分かるように、つまみを出す
        .presentationDragIndicator(.visible)
        // 開いたら、すぐに店名を打てるようにする
        .onAppear { isStoreNameFocused = true }
    }

    private var storeNameField: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.fieldCornerRadius)
        // 見た目は、新規記録の画面の入力欄と同じにする（白い背景、角丸、入力している間は青い枠）
        return TextField("店舗名を入力", text: $storeName)
            .font(.appBody)
            .focused($isStoreNameFocused)
            .submitLabel(.done)
            .onSubmit(save)
            .accessibilityLabel("店舗名")
            .padding(.horizontal, Layout.fieldHorizontalPadding)
            .frame(height: Layout.fieldHeight)
            .background(Color.white, in: shape)
            .overlay {
                shape.strokeBorder(isStoreNameFocused ? Color.appSecondary : Color.appFieldBorder,
                                   lineWidth: Layout.borderWidth)
            }
    }

    /// 新規記録の画面の保存ボタンと同じ見た目のボタン。押すと沈み込む
    private var saveButton: some View {
        Button(action: save) {
            Text(saveButtonTitle)
                .font(.appButton)
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: Layout.saveButtonHeight)
                .background(Color.appSuccess, in: RoundedRectangle(cornerRadius: Layout.saveButtonCornerRadius))
        }
        .buttonStyle(PushDownButtonStyle(shadowColor: .appSuccessShadow))
    }

    /// 保存しなかったときと、保存できなかったときは、シートを開いたまま知らせる（入れた文字は残す）。
    /// 文言は、記録の登録・編集画面と同じ
    private func save() {
        switch onSave() {
        case .saved, nil:
            break
        case .invalid(let error):
            showAlert(title: "エラー", message: error.message)
        case .failed:
            showAlert(title: "保存エラー", message: "データの保存に失敗しました。空き容量を確認してください。")
        }
    }

    private func showAlert(title: String, message: String) {
        alertContent = AlertContent(title: title, message: message)
        isShowingAlert = true
    }

    private enum Layout {
        static let contentPadding: CGFloat = 16
        static let contentSpacing: CGFloat = 20

        // 入力欄と保存のボタンの大きさは、新規記録の画面と同じにする
        static let fieldHeight: CGFloat = 48
        static let fieldHorizontalPadding: CGFloat = 16
        static let fieldCornerRadius: CGFloat = 12
        static let borderWidth: CGFloat = 2

        static let saveButtonHeight: CGFloat = 54
        static let saveButtonCornerRadius: CGFloat = 16
    }
}
