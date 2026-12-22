//
//  ShopToVisitListView.swift
//  mennikki
//

import SwiftUI

/// 行きたいお店の一覧画面
/// - 中央: 行きたいお店の一覧（左にチェックのボタン、右に店名）か、1 件もないときの表示
/// - ナビゲーションバー: 行きたいお店を足す＋ボタン
///
/// ＋ボタンと店名を押すと店名を入れるシートを、左にスワイプすると削除のボタンを、チェックを押すと記録するかを聞く窓を出す。
/// 取り出しと保存は ShopToVisitListViewModel が受け持つ。この画面は、表示と、シートと窓の出し入れだけを行う。
/// 新規記録の画面を開くことは、この画面を入れている RecordTabsView が受け持つ
struct ShopToVisitListView: View {

    let viewModel: ShopToVisitListViewModel
    /// チェックを押して「記録する」を選んだとき
    let onRecord: (ShopToVisit) -> Void

    /// 追加のシートに入っている文字。追加できたときだけ空にする（キャンセルのあとに開き直しても、打ち直さずに済むように）
    @State private var newStoreNameText = ""
    /// 店名を直すシートに入っている文字
    @State private var renamedStoreNameText = ""
    @State private var isShowingAddSheet = false
    /// 店名を直しているお店
    @State private var shopToRename: ShopToVisit?
    /// チェックを押したお店。記録するかを聞いている
    @State private var checkedShop: ShopToVisit?
    /// 削除してよいかを聞いているお店
    @State private var shopToDelete: ShopToVisit?
    /// 「記録せずに消す」を選んだお店。チェックの印を見せてから消すので、消すまでの間は、チェックの印を出して、押せなくする
    @State private var shopIDsBeingCheckedOff: Set<ShopToVisit.ID> = []
    @State private var isShowingDeleteError = false

    var body: some View {
        // 式が長いと型を決めるのに時間がかかりすぎるので、画面と、シート・窓（アラート）を分けて組み立てる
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
        withConfirmationAlerts(withStoreNameSheets(screen))
    }

    private var shopList: some View {
        List {
            ForEach(viewModel.shops) { shop in
                row(for: shop)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        // ここではまだ消さず、確認を出してから消すので、すぐに消すことを表す role（destructive）は付けず、色だけを付ける
                        Button {
                            // チェックの印を見せてから消そうとしているお店は、もう消すので、聞かない
                            guard !shopIDsBeingCheckedOff.contains(shop.id) else { return }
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
        let isBeingCheckedOff = shopIDsBeingCheckedOff.contains(shop.id)
        return HStack(spacing: Layout.rowSpacing) {
            Button {
                checkedShop = shop
            } label: {
                Image(systemName: isBeingCheckedOff ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: Layout.checkIconSize, weight: .medium))
                    .foregroundStyle(Color.appPrimary)
                    // ○ からチェックの印に変えるときに、印を入れ替える動きを付ける
                    .contentTransition(.symbolEffect(.replace))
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
        // チェックの印を見せてから消すまでの間に、もう一度チェックを押したり、店名を直したりできないようにする
        .allowsHitTesting(!isBeingCheckedOff)
    }

    // MARK: - 追加・編集・削除

    private func startAdding() {
        isShowingAddSheet = true
    }

    private func startRenaming(_ shop: ShopToVisit) {
        renamedStoreNameText = shop.storeName ?? ""
        shopToRename = shop
    }

    /// 追加できたら、シートを閉じて、入れた文字を消す。追加できなかったときは、シートが知らせる
    private func addShop() -> ShopToVisitListViewModel.SaveResult {
        let result = viewModel.add(storeName: newStoreNameText)
        if result == .saved {
            newStoreNameText = ""
            isShowingAddSheet = false
        }
        return result
    }

    /// 直せたら、シートを閉じる。直せなかったときは、シートが知らせる
    private func rename(_ shop: ShopToVisit) -> ShopToVisitListViewModel.SaveResult {
        let result = viewModel.rename(shop, to: renamedStoreNameText)
        if result == .saved {
            shopToRename = nil
        }
        return result
    }

    private func delete(_ shop: ShopToVisit) {
        if !viewModel.delete(shop) {
            isShowingDeleteError = true
        }
    }

    /// 「記録せずに消す」を選んだとき。消したことが分かるように、○ をチェックの印に変えて少し見せてから、行を消す。
    /// 消せなかったときは、○ に戻して知らせる
    private func checkOffAndDelete(_ shop: ShopToVisit) {
        guard !shopIDsBeingCheckedOff.contains(shop.id) else { return }

        withAnimation {
            _ = shopIDsBeingCheckedOff.insert(shop.id)
        }
        Task {
            try? await Task.sleep(for: Layout.checkedOffDisplayDuration)
            // 消すと、一覧（ShopToVisitListViewModel の shops）がすぐに変わるので、行が消える動きを付ける
            withAnimation {
                delete(shop)
            }
            shopIDsBeingCheckedOff.remove(shop.id)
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
        /// 「記録せずに消す」を選んでから、チェックの印を見せて、行を消すまでの時間
        static let checkedOffDisplayDuration: Duration = .seconds(0.5)
    }
}

// MARK: - シートと窓（アラート）

private extension ShopToVisitListView {

    /// 店名を入れるシート（追加と編集）を付ける
    func withStoreNameSheets(_ content: some View) -> some View {
        content
            .sheet(isPresented: $isShowingAddSheet) {
                ShopNameSheet(
                    title: "行きたいお店を追加",
                    saveButtonTitle: "追加する",
                    storeName: $newStoreNameText,
                    onSave: addShop
                )
            }
            .sheet(item: $shopToRename) { shop in
                ShopNameSheet(
                    title: "店名を編集",
                    saveButtonTitle: "保存する",
                    storeName: $renamedStoreNameText,
                    onSave: { rename(shop) }
                )
            }
    }

    /// 記録するか、削除してよいかを聞く窓と、消せなかったことを知らせる窓を付ける
    func withConfirmationAlerts(_ content: some View) -> some View {
        content
            .alert("このラーメンを記録しますか？", isPresented: isPresenting($checkedShop), presenting: checkedShop) { shop in
                Button("記録する") { onRecord(shop) }
                Button("記録せずに消す", role: .destructive) { checkOffAndDelete(shop) }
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
            .alert("エラー", isPresented: $isShowingDeleteError) {
                Button("OK") {}
            } message: {
                Text("行きたいお店の削除に失敗しました")
            }
    }
}
