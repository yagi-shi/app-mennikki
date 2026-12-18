//
//  RecordListView.swift
//  mennikki
//

import SwiftUI

/// 記録一覧画面
/// - 上部: 店名の検索欄
/// - 中央: 記録のカードの一覧か、記録がないときの表示
/// - 右下: 新しい記録を追加する＋ボタン
/// - ナビゲーションバー: 種類と都道府県のフィルターのボタン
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
    @FocusState private var isSearchFieldFocused: Bool
    /// 検索欄の高さ。「検索を終了」の丸を、検索欄と同じ高さにするのに使う
    @State private var searchFieldHeight: CGFloat = Layout.searchFieldMinHeight
    /// 「検索を終了」の × の大きさ。移行前の UIKit の画面と同じく、検索欄の文字と一緒に大きくする
    @ScaledMetric(relativeTo: .callout) private var searchCancelIconSize = Layout.searchCancelIconSize

    /// フィルターのボタンを押したときに出す選択肢
    @State private var ramenTypeOptions: [RamenType] = []
    @State private var prefectureOptions: [Prefecture] = []
    @State private var isShowingRamenTypeFilter = false
    @State private var isShowingPrefectureFilter = false
    /// 選択肢がないときに、そのことを知らせる
    @State private var isShowingNoRamenTypeAlert = false
    @State private var isShowingNoPrefectureAlert = false
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        VStack(spacing: 0) {
            searchBar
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
        }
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
        // 検索バーとつなげて見せるため、ナビゲーションバーの背景と下の線を出さない。
        // バーの後ろには、検索バーの白い背景が伸びるので、バーは白く見える
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar { filterButtons }
        // ほかの画面やタブへ移るときに、キーボードを閉じる（検索の文字は残す）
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
    }

    // MARK: - 検索欄

    /// 入力を始めると出て、文字が残っている間は出たままにする
    private var isSearchCancelButtonVisible: Bool {
        isSearchFieldFocused || !searchFieldText.isEmpty
    }

    private var searchBar: some View {
        HStack(spacing: Layout.searchFieldToCancelSpacing - Layout.searchCancelHitPadding) {
            searchField
            if isSearchCancelButtonVisible {
                searchCancelButton
                    .transition(.opacity)
            }
        }
        .padding(.leading, Layout.searchBarHorizontalPadding)
        .padding(
            .trailing,
            isSearchCancelButtonVisible
                ? Layout.searchBarHorizontalPadding - Layout.searchCancelHitPadding
                : Layout.searchBarHorizontalPadding
        )
        .padding(.vertical, Layout.searchBarVerticalPadding)
        .background(Color.white)
        .overlay(alignment: .bottom) {
            // ナビゲーションバーとつなげて見せるため、バーの下の線の代わりに、検索バーの下に線を引く
            Rectangle()
                .fill(Color.appBorder)
                .frame(height: 1 / displayScale)
        }
        .animation(.easeInOut(duration: Layout.searchCancelAnimationDuration), value: isSearchCancelButtonVisible)
    }

    private var searchField: some View {
        HStack(spacing: 0) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: Layout.searchIconSize))
                .foregroundStyle(Color.appSecondaryText)
                .frame(width: Layout.searchIconWidth)
                .padding(.leading, Layout.searchIconLeadingPadding)
                // 移行前の UIKit の画面と同じく、虫めがねの右端と文字の始まりを少し重ねる
                .frame(width: Layout.searchIconAreaWidth, alignment: .leading)
                .accessibilityHidden(true)
            TextField("店名で検索", text: $searchFieldText)
                .font(.appSearchField)
                .tint(Color.appPrimary)
                .focused($isSearchFieldFocused)
                .submitLabel(.search)
                .accessibilityLabel("店名で検索")
            if isSearchFieldFocused && !searchFieldText.isEmpty {
                searchClearButton
            }
        }
        .padding(.vertical, Layout.searchFieldVerticalPadding)
        .frame(minHeight: Layout.searchFieldMinHeight)
        .background(Color.appSearchFieldBackground, in: RoundedRectangle(cornerRadius: Layout.searchFieldCornerRadius))
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { height in
            searchFieldHeight = height
        }
    }

    /// 入力中に、欄の中に出す消去ボタン。押すと文字だけを消し、入力は続ける
    private var searchClearButton: some View {
        Button {
            clearSearchFieldText()
        } label: {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: Layout.searchClearIconSize))
                // iOS の標準の消去ボタンと同じ色（UIKit の tertiaryLabel と同じ値）。
                // 外側で決めた文字の色に対する段階なので、外側で文字の色を決めると、この色も変わる
                .foregroundStyle(.tertiary)
                .padding(.horizontal, Layout.searchClearHorizontalPadding)
                .padding(.vertical, Layout.searchClearVerticalHitPadding)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // 押せる範囲を広げた分で、検索欄が高くならないようにする
        .padding(.vertical, -Layout.searchClearVerticalHitPadding)
        .accessibilityLabel("テキストを消去")
    }

    /// 欄の文字を消す。入力は続ける
    // HACK: 一度に空にすると、文字は空になっても、欄の表示だけが残ることがある（英字でも、確定した日本語でも起きる）。
    // TextField の不具合で、iOS 17 ごろから報告がある（https://developer.apple.com/forums/thread/776161 ）。
    // 1 文字消してから、次の順番で残りを消すと、表示も消える。
    // 標準の検索（.searchable）なら要らないが、iOS 26 で検索を終える × がアプリの色にならないので、使わない（#93 で決めた）
    private func clearSearchFieldText() {
        guard !searchFieldText.isEmpty else { return }

        searchFieldText.removeLast()
        DispatchQueue.main.async {
            searchFieldText = ""
        }
    }

    /// 検索を終了するボタン。欄の中の消去ボタン（塗りつぶしの丸に ×）と見分けられるよう、
    /// 丸い背景に × の記号を、押せるものの色で出す。押せる範囲は丸より広くする（標準の文字サイズで 44pt）
    private var searchCancelButton: some View {
        Button {
            endSearch()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: searchCancelIconSize, weight: .semibold))
                .foregroundStyle(Color.appPrimary)
                .frame(width: searchFieldHeight, height: searchFieldHeight)
                .background(Color.appSearchFieldBackground, in: Circle())
                .padding(Layout.searchCancelHitPadding)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // 押せる範囲を広げた分で、検索バーが高くならないようにする
        .padding(.vertical, -Layout.searchCancelHitPadding)
        .accessibilityLabel("検索を終了")
    }

    private func endSearch() {
        searchFieldText = ""
        closeKeyboard()
        viewModel.endSearch()
    }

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
        // （「検索を終了」の × だけは、移行前の UIKit の画面と同じく、検索欄の文字と一緒に大きくする）
        static let searchIconSize: CGFloat = 17
        static let searchClearIconSize: CGFloat = 17
        static let searchCancelIconSize: CGFloat = 16
        static let addIconSize: CGFloat = 22

        static let searchBarHorizontalPadding: CGFloat = 16
        static let searchBarVerticalPadding: CGFloat = 8
        /// 検索欄のいちばん低い高さ（文字が大きいときは、文字に合わせて高くする）
        static let searchFieldMinHeight: CGFloat = 36
        /// 検索欄の、文字の上下の余白。SwiftUI の入力欄は、UIKit の文字の行の高さより少し高いので、その分だけ減らしている
        static let searchFieldVerticalPadding: CGFloat = 7
        static let searchFieldCornerRadius: CGFloat = 10
        /// 検索欄の左の、虫めがねを置く幅（文字はこの右から始まる）
        static let searchIconAreaWidth: CGFloat = 36
        static let searchIconWidth: CGFloat = 28
        static let searchIconLeadingPadding: CGFloat = 10
        static let searchClearHorizontalPadding: CGFloat = 8
        /// 消去ボタンの、×の上下の押せる範囲
        static let searchClearVerticalHitPadding: CGFloat = 8
        /// 検索欄と「検索を終了」の丸の間
        static let searchFieldToCancelSpacing: CGFloat = 8
        /// 「検索を終了」の、丸の外側の押せる範囲
        static let searchCancelHitPadding: CGFloat = 4
        static let searchCancelAnimationDuration: TimeInterval = 0.25

        static let addButtonSize: CGFloat = 56
        static let addButtonMargin: CGFloat = 20
        /// いちばん下のカードが＋ボタンに隠れないように、一覧の下に足す余白（＋ボタンの大きさと余白の分）
        static let addButtonClearance: CGFloat = 88
        static let gridBottomPadding: CGFloat = RecordGridView.Layout.gridPadding + addButtonClearance
    }
}
