//
//  RecordListView.swift
//  mennikki
//

import SwiftUI

/// 記録一覧画面
/// - ナビゲーションバー: タイトル、種類と都道府県のフィルターのボタン、その下に店名の検索欄（標準の検索）
/// - 中央: 記録のカードの一覧か、記録がないときの表示
/// - 右下: 新しい記録を追加する＋ボタン
///
/// 記録の取り出しと絞り込みは RecordListViewModel が受け持つ。この画面は、表示だけを行う。
/// 詳細画面へ進むことと、新規記録の画面を開くことは、この画面を入れている RecordTabsView が受け持つ
struct RecordListView: View {

    let viewModel: RecordListViewModel
    /// カードを押したとき
    let onSelectRecord: (Record) -> Void
    /// ＋ボタンを押したとき
    let onAdd: () -> Void

    /// 検索欄に入っている文字。絞り込みに使う文字（ViewModel の filter.searchText）は、打ち終わってから変わる
    @State private var searchFieldText = ""
    /// 検索中かどうか。検索を終えるボタン（iOS 18 は「キャンセル」、iOS 26 は欄の右の ×）を押すと false になる
    @State private var isSearching = false
    @FocusState private var isSearchFieldFocused: Bool

    /// フィルターのボタンを押したときに出す選択肢
    @State private var ramenTypeOptions: [RamenType] = []
    @State private var prefectureOptions: [Prefecture] = []
    @State private var isShowingRamenTypeFilter = false
    @State private var isShowingPrefectureFilter = false
    /// 選択肢がないときに、そのことを知らせる
    @State private var isShowingNoRamenTypeAlert = false
    @State private var isShowingNoPrefectureAlert = false

    var body: some View {
        ZStack {
            if !viewModel.records.isEmpty {
                RecordGridView(
                    viewModel: viewModel,
                    bottomPadding: Layout.gridBottomPadding,
                    onSelect: { record in
                        closeKeyboard()
                        onSelectRecord(record)
                    }
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appBackground)
        .overlay {
            if viewModel.records.isEmpty {
                RecordListEmptyStateView(emptyState: viewModel.emptyState)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            addButton
        }
        // キーボードが出ても、一覧と＋ボタンを動かさない
        .ignoresSafeArea(.keyboard)
        .navigationTitle("記録")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { filterButtons }
        .searchable(
            text: $searchFieldText,
            isPresented: $isSearching,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "店名で検索"
        )
        // 検索中も、タイトルとフィルターのボタンを隠さない（既定では隠れて、検索しながら絞り込めなくなる）
        .searchPresentationToolbarBehavior(.avoidHidingContent)
        .searchFocused($isSearchFieldFocused)
        // ほかのタブへ移るときに、キーボードを閉じる（検索の文字は残す）
        .onDisappear { closeKeyboard() }
        .alert("ラーメンの種類でフィルター", isPresented: $isShowingNoRamenTypeAlert) {
            Button("OK") {}
        } message: {
            Text("記録がありません")
        }
        .alert("都道府県フィルター", isPresented: $isShowingNoPrefectureAlert) {
            Button("OK") {}
        } message: {
            Text("都道府県が登録された記録がありません")
        }
        .onChange(of: searchFieldText) { _, searchText in
            viewModel.setSearchTextAfterTyping(searchText)
        }
        .onChange(of: isSearching) { _, isStillSearching in
            // 検索を終えるボタンで終えたときは、打ち終わるのを待たずに、すぐに店名の検索を外す
            if !isStillSearching {
                viewModel.endSearch()
            }
        }
    }

    // MARK: - 検索欄

    /// キーボードを閉じる。検索の文字は残す
    private func closeKeyboard() {
        isSearchFieldFocused = false
    }

    // MARK: - ＋ボタン

    private var addButton: some View {
        Button {
            closeKeyboard()
            onAdd()
        } label: {
            Image(systemName: "plus")
                .font(.system(size: Layout.addIconSize, weight: .bold))
                .foregroundStyle(Color.white)
                .frame(width: Layout.addButtonSize, height: Layout.addButtonSize)
                .background(Color.appPrimary, in: Circle())
        }
        .buttonStyle(PushDownButtonStyle(shadowColor: .appPrimaryShadow))
        .accessibilityLabel("新しい記録を追加")
        .padding(Layout.addButtonMargin)
    }

    // MARK: - フィルター

    /// 右から、種類、都道府県の順に並べる
    @ToolbarContentBuilder
    private var filterButtons: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            filterButton(
                symbolName: "mappin.circle",
                isActive: viewModel.filter.isPrefectureFilterActive,
                accessibilityLabel: "都道府県でフィルター",
                action: showPrefectureFilter
            )
            // iPad では、選択肢をボタンのそばに出す
            .confirmationDialog("都道府県でフィルター", isPresented: $isShowingPrefectureFilter, titleVisibility: .visible) {
                prefectureFilterChoices
            } message: {
                Text("選択してください")
            }

            filterButton(
                symbolName: "line.3.horizontal.decrease.circle",
                isActive: viewModel.filter.isRamenTypeFilterActive,
                accessibilityLabel: "種類でフィルター",
                action: showRamenTypeFilter
            )
            .confirmationDialog("ラーメンの種類でフィルター", isPresented: $isShowingRamenTypeFilter, titleVisibility: .visible) {
                ramenTypeFilterChoices
            } message: {
                Text("選択してください")
            }
        }
    }

    /// 適用中のフィルターは、アイコンを塗りつぶしにする
    private func filterButton(
        symbolName: String,
        isActive: Bool,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: isActive ? "\(symbolName).fill" : symbolName)
        }
        .tint(Color.appPrimary)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(isActive ? "適用中" : "")
    }

    private func showRamenTypeFilter() {
        // 記録にある種類と、選んでいる種類（記録がなくなったものを含む）だけを出す
        ramenTypeOptions = viewModel.ramenTypeOptions()
        if ramenTypeOptions.isEmpty {
            isShowingNoRamenTypeAlert = true
        } else {
            isShowingRamenTypeFilter = true
        }
    }

    private func showPrefectureFilter() {
        // 記録にある都道府県だけを出す
        prefectureOptions = viewModel.prefectureOptions()
        if prefectureOptions.isEmpty {
            isShowingNoPrefectureAlert = true
        } else {
            isShowingPrefectureFilter = true
        }
    }

    /// 種類は、2 つ以上選べる。選んでいる種類に ✓ を付ける
    @ViewBuilder
    private var ramenTypeFilterChoices: some View {
        ForEach(ramenTypeOptions, id: \.self) { ramenType in
            let isSelected = viewModel.filter.selectedRamenTypes.contains(ramenType)
            Button(isSelected ? "✓ \(ramenType.rawValue)" : ramenType.rawValue) {
                viewModel.toggleRamenType(ramenType)
            }
        }
        if viewModel.filter.isRamenTypeFilterActive {
            Button("フィルターをクリア", role: .destructive) {
                viewModel.clearRamenTypes()
            }
        }
        Button("完了", role: .cancel) {}
    }

    /// 都道府県は、1 つだけ選べる。選んでいる都道府県に ✓ を付ける
    @ViewBuilder
    private var prefectureFilterChoices: some View {
        ForEach(prefectureOptions, id: \.self) { prefecture in
            let isSelected = viewModel.filter.selectedPrefecture == prefecture
            Button(isSelected ? "✓ \(prefecture.rawValue)" : prefecture.rawValue) {
                viewModel.togglePrefecture(prefecture)
            }
        }
        if viewModel.filter.isPrefectureFilterActive {
            Button("フィルターをクリア", role: .destructive) {
                viewModel.clearPrefecture()
            }
        }
        Button("完了", role: .cancel) {}
    }

    private enum Layout {
        // SF Symbols のアイコンの大きさ。移行前の UIKit の画面と同じく、「テキストサイズ」の設定では変えない
        static let addIconSize: CGFloat = 22

        static let addButtonSize: CGFloat = 56
        static let addButtonMargin: CGFloat = 20
        /// いちばん下のカードが＋ボタンに隠れないように、一覧の下に足す余白（＋ボタンの大きさと余白の分）
        static let addButtonClearance: CGFloat = 88
        static let gridBottomPadding: CGFloat = RecordGridView.Layout.gridPadding + addButtonClearance
    }
}
