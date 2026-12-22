//
//  ShopToVisitListView.swift
//  mennikki
//

import SwiftUI

/// 行きたいお店の一覧画面
/// - 中央: 行きたいお店の一覧（左にチェックのボタン、右に店名）か、1 件もないときの表示
/// - ナビゲーションバー: 行きたいお店を足す＋ボタン
///
/// 店名を押すと店名を直す窓を、左にスワイプすると削除のボタンを、チェックを押すと記録するかを聞く窓を出す。
/// 取り出しと保存は ShopToVisitListViewModel が受け持つ。この画面は、表示と、窓の出し入れだけを行う。
/// 新規記録の画面を開くことは、この画面を入れている RecordTabsView が受け持つ
struct ShopToVisitListView: View {

    let viewModel: ShopToVisitListViewModel
    /// チェックを押して「記録する」を選んだとき
    let onRecord: (ShopToVisit) -> Void

    /// 追加の窓に入っている文字。追加できたときだけ空にする（エラーやキャンセルのあとに開き直しても、打ち直さずに済むように）
    @State private var newStoreNameText = ""
    /// 店名を直す窓に入っている文字
    @State private var renamedStoreNameText = ""
    @State private var isShowingAddAlert = false
    /// 店名を直しているお店
    @State private var shopToRename: ShopToVisit?
    /// チェックを押したお店。記録するかを聞いている
    @State private var checkedShop: ShopToVisit?
    /// 削除してよいかを聞いているお店
    @State private var shopToDelete: ShopToVisit?
    @State private var alertContent: AlertContent?

    private struct AlertContent {
        let title: String
        let message: String
    }

    var body: some View {
        // 式が長いと型を決めるのに時間がかかりすぎるので、画面と窓（アラート）を分けて組み立てる
        let screen = shopList
            .overlay {
                if viewModel.shops.isEmpty {
                    EmptyStateView(
                        iconName: "checklist",
                        title: "行きたいお店がありません",
                        subtitle: "＋ボタンから、行きたいお店を追加しましょう！"
                    )
                }
            }
            .navigationTitle("行きたいお店")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: startAdding) {
                        Image(systemName: "plus")
                    }
                    // iOS 26 のバーのボタンは、アクセントカラーでは色が付かず黒になるので、ここで色を決める
                    .tint(Color.appPrimary)
                    .accessibilityLabel("行きたいお店を追加")
                }
            }
        withConfirmationAlerts(withStoreNameAlerts(screen))
    }

    private var shopList: some View {
        List {
            ForEach(viewModel.shops) { shop in
                row(for: shop)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        // ここではまだ消さず、確認を出してから消すので、すぐに消すことを表す role（destructive）は付けず、色だけを付ける
                        Button {
                            shopToDelete = shop
                        } label: {
                            Label("削除", systemImage: "trash")
                        }
                        .tint(Color.appPrimary)
                    }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.appBackground)
    }

    // MARK: - 行

    private func row(for shop: ShopToVisit) -> some View {
        let storeName = shop.storeName ?? ""
        return HStack(spacing: Layout.rowSpacing) {
            Button {
                checkedShop = shop
            } label: {
                Image(systemName: "circle")
                    .font(.system(size: Layout.checkIconSize, weight: .medium))
                    .foregroundStyle(Color.appPrimary)
                    .frame(width: Layout.checkTapSize, height: Layout.checkTapSize)
                    .contentShape(Rectangle())
            }
            // 一覧の行の中に 2 つのボタンを置くので、押した場所のボタンだけが反応するようにする
            .buttonStyle(.plain)
            .accessibilityLabel("\(storeName)に行った")
            .accessibilityHint("このお店のラーメンを記録するかを選べます")

            Button {
                startRenaming(shop)
            } label: {
                Text(storeName)
                    .font(.appStoreName)
                    .foregroundStyle(Color.appText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("店名を直せます")
        }
    }

    // MARK: - 追加・編集・削除

    private func startAdding() {
        isShowingAddAlert = true
    }

    private func startRenaming(_ shop: ShopToVisit) {
        renamedStoreNameText = shop.storeName ?? ""
        shopToRename = shop
    }

    private func addShop() {
        let result = viewModel.add(storeName: newStoreNameText)
        if result == .saved {
            newStoreNameText = ""
        }
        showAlert(for: result)
    }

    private func rename(_ shop: ShopToVisit) {
        showAlert(for: viewModel.rename(shop, to: renamedStoreNameText))
    }

    private func delete(_ shop: ShopToVisit) {
        if !viewModel.delete(shop) {
            alertContent = AlertContent(title: "エラー", message: "行きたいお店の削除に失敗しました")
        }
    }

    /// 保存しなかったときと、保存できなかったときに、そのことを知らせる。文言は、記録の登録・編集画面と同じ
    private func showAlert(for result: ShopToVisitListViewModel.SaveResult) {
        switch result {
        case .saved:
            break
        case .invalid(let error):
            alertContent = AlertContent(title: "エラー", message: error.message)
        case .failed:
            alertContent = AlertContent(title: "保存エラー", message: "データの保存に失敗しました。空き容量を確認してください。")
        }
    }

    /// 値があるときに窓を出し、窓を閉じたら値を消す
    private func isPresenting<Item>(_ item: Binding<Item?>) -> Binding<Bool> {
        Binding(
            get: { item.wrappedValue != nil },
            set: { isPresented in
                if !isPresented { item.wrappedValue = nil }
            }
        )
    }

    private enum Layout {
        static let rowSpacing: CGFloat = 4
        // SF Symbols のアイコンの大きさ。ほかの画面のアイコンと同じく、「テキストサイズ」の設定では変えない
        static let checkIconSize: CGFloat = 24
        /// チェックのボタンを押せる範囲。Apple の勧める、押せるものの最小の大きさ（44 ポイント）にする
        static let checkTapSize: CGFloat = 44
    }
}

// MARK: - 窓（アラート）

private extension ShopToVisitListView {

    /// 店名を入れる窓（追加と編集）を付ける
    func withStoreNameAlerts(_ content: some View) -> some View {
        content
            .alert("行きたいお店を追加", isPresented: $isShowingAddAlert) {
                TextField("店名", text: $newStoreNameText)
                Button("キャンセル", role: .cancel) {}
                Button("追加", action: addShop)
            }
            .alert("店名を編集", isPresented: isPresenting($shopToRename), presenting: shopToRename) { shop in
                TextField("店名", text: $renamedStoreNameText)
                Button("キャンセル", role: .cancel) {}
                Button("保存") { rename(shop) }
            }
    }

    /// 記録するか、削除してよいかを聞く窓と、うまくいかなかったことを知らせる窓を付ける
    func withConfirmationAlerts(_ content: some View) -> some View {
        content
            .alert("このラーメンを記録しますか？", isPresented: isPresenting($checkedShop), presenting: checkedShop) { shop in
                Button("記録する") { onRecord(shop) }
                Button("記録せずに消す", role: .destructive) { delete(shop) }
                Button("やめる", role: .cancel) {}
            } message: { shop in
                Text(shop.storeName ?? "")
            }
            .alert("行きたいお店から削除しますか？", isPresented: isPresenting($shopToDelete), presenting: shopToDelete) { shop in
                Button("キャンセル", role: .cancel) {}
                Button("削除", role: .destructive) { delete(shop) }
            } message: { _ in
                Text("この操作は取り消せません")
            }
            .alert(alertContent?.title ?? "", isPresented: isPresenting($alertContent), presenting: alertContent) { _ in
                Button("OK") {}
            } message: { content in
                Text(content.message)
            }
    }
}
