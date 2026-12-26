//
//  RecordTabsView.swift
//  mennikki
//

import SwiftUI
import CoreData
import StoreKit

/// 記録、お気に入り、行きたいお店のタブ。
/// タブごとに、一覧から詳細画面へ進む道のり（NavigationStack）と、全画面で開く登録・編集画面を持つ（行きたいお店のタブは、詳細画面へは進まない）。
/// どの画面を開いているかは RecordTabNavigation が受け持つ。この View は、その状態に合わせて画面を出す。
/// 選んでいるタブの色は、アプリのアクセントカラー（アセットカタログの AccentColor）で決まる。
/// タブに tint を付けると、iOS 26 で、中の画面のアラートや選択肢のボタンまで赤になるので、付けない
struct RecordTabsView: View {

    /// 記録の読み書きに使う。省くと shared を使う。中の画面の ViewModel には、すべてこれを渡す
    var dataManager: CoreDataManager = .shared

    var body: some View {
        TabView {
            Tab("記録", systemImage: "fork.knife") {
                RecordListTab(dataManager: dataManager)
                    .appTabBar()
            }
            Tab("お気に入り", systemImage: "heart.fill") {
                FavoriteListTab(dataManager: dataManager)
                    .appTabBar()
            }
            Tab("行きたい", systemImage: "checklist") {
                ShopToVisitListTab(dataManager: dataManager)
                    .appTabBar()
            }
        }
    }
}

// MARK: - タブ

/// 記録のタブ。記録一覧から、詳細画面と、登録・編集画面を開く
private struct RecordListTab: View {

    let dataManager: CoreDataManager
    @State private var viewModel: RecordListViewModel
    @State private var navigation = RecordTabNavigation()

    init(dataManager: CoreDataManager) {
        self.dataManager = dataManager
        // 移行前の画面と同じく、一覧を最初に描く前に記録を読んでおく。
        // State の初期値は、この View が作り直されるたびに作られるが、使うのは最初の 1 つだけ（ほかは捨てられる）。
        // 作り直されるのはタブの画面が作り直されるときだけで、まれなので、読み直しの手間は気にしない
        let viewModel = RecordListViewModel(scope: .allRecords, dataManager: dataManager)
        viewModel.load()
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack(path: $navigation.path) {
            RecordListView(
                viewModel: viewModel,
                onSelectRecord: navigation.showDetail(of:),
                onAdd: navigation.showNewRecordEditor
            )
            // 記録一覧のバーの見た目は、検索バーとつなげて見せるため、RecordListView が決める
            .recordDetailDestination(navigation: navigation, dataManager: dataManager)
        }
        .recordEditor(navigation: navigation, dataManager: dataManager)
    }
}

/// お気に入りのタブ。お気に入り一覧から、詳細画面と、編集画面を開く
private struct FavoriteListTab: View {

    let dataManager: CoreDataManager
    @State private var viewModel: RecordListViewModel
    @State private var navigation = RecordTabNavigation()
    /// 一覧が出るたびに変えて、カードを出し直す（浮かび上がらせ直す）
    @State private var revealTrigger = 0

    init(dataManager: CoreDataManager) {
        self.dataManager = dataManager
        // 記録のタブ（RecordListTab）と同じく、最初に描く前に記録を読んでおく
        let viewModel = RecordListViewModel(scope: .favoritesOnly, dataManager: dataManager)
        viewModel.load()
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack(path: $navigation.path) {
            FavoriteListView(
                viewModel: viewModel,
                revealTrigger: revealTrigger,
                onSelectRecord: navigation.showDetail(of:)
            )
            .onAppear {
                // 詳細画面でお気に入りを外して戻ったときに、一覧から消すため、出るたびに読み直す
                viewModel.reload()
                revealTrigger += 1
            }
            .appNavigationBar()
            .recordDetailDestination(navigation: navigation, dataManager: dataManager)
        }
        .recordEditor(navigation: navigation, dataManager: dataManager)
    }
}

/// 行きたいお店のタブ。チェックで「記録する」を選んだお店から、新規記録の画面を開く
private struct ShopToVisitListTab: View {

    let dataManager: CoreDataManager
    @State private var viewModel: ShopToVisitListViewModel
    @State private var navigation = RecordTabNavigation()

    init(dataManager: CoreDataManager) {
        self.dataManager = dataManager
        // 記録のタブ（RecordListTab）と同じく、最初に描く前に読んでおく
        let viewModel = ShopToVisitListViewModel(dataManager: dataManager)
        viewModel.load()
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ShopToVisitListView(
                viewModel: viewModel,
                onRecord: navigation.showNewRecordEditor(for:)
            )
            .appNavigationBar()
        }
        .recordEditor(navigation: navigation, dataManager: dataManager)
    }
}

// MARK: - 詳細画面

/// 詳細画面。編集画面を閉じ始めたときと、画面がもう一度出たときに、記録を読み直す。記録が消えていたら、一覧に戻る
private struct RecordDetailScreen: View {

    let navigation: RecordTabNavigation
    @State private var viewModel: RecordDetailViewModel

    init(recordID: NSManagedObjectID, navigation: RecordTabNavigation, dataManager: CoreDataManager) {
        self.navigation = navigation
        // 移行前の画面と同じく、最初に描く前に記録を読んでおく。
        // 一覧のタブが描き直されるたびに作り直されることがあるが、読むのは 1 件だけなので軽い（使うのは最初の 1 つだけ）
        let viewModel = RecordDetailViewModel(recordID: recordID, dataManager: dataManager)
        viewModel.reload()
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        RecordDetailView(
            viewModel: viewModel,
            onEdit: showEditor,
            onDelete: navigation.closeDetail
        )
        .appNavigationBar()
        // ほかのタブで記録を変えたり消したりしてから、このタブに戻ったときのため
        .onAppear(perform: reloadRecord)
        .onChange(of: navigation.editorClosingCount, reloadRecord)
    }

    private func showEditor() {
        guard let record = viewModel.record else { return }

        navigation.showEditor(for: record)
    }

    /// 変わった内容を出す。記録が消えていたら、一覧に戻る
    private func reloadRecord() {
        viewModel.reload()
        if viewModel.shouldClose {
            navigation.closeDetail()
        }
    }
}

// MARK: - 登録・編集画面

/// 登録・編集画面を全画面で開く。保存して閉じ、記録の総数が節目になったときは、閉じ終わったあとにストア評価を頼む
private struct RecordEditorPresenter: ViewModifier {

    @Bindable var navigation: RecordTabNavigation
    let dataManager: CoreDataManager
    @Environment(\.requestReview) private var requestReview

    func body(content: Content) -> some View {
        content
            .fullScreenCover(item: $navigation.editor, onDismiss: requestReviewIfNeeded) { editor in
                RecordEditorScreen(editor: editor, navigation: navigation, dataManager: dataManager)
            }
    }

    private func requestReviewIfNeeded() {
        if navigation.takeReviewRequest() {
            requestReview()
        }
    }
}

/// 登録・編集画面。入力の値を持つ ViewModel を、画面を開いている間、作り直さずに持ち続ける
private struct RecordEditorScreen: View {

    let navigation: RecordTabNavigation
    @State private var viewModel: AddRecordViewModel

    init(editor: RecordTabNavigation.Editor, navigation: RecordTabNavigation, dataManager: CoreDataManager) {
        self.navigation = navigation
        switch editor {
        case .newRecord:
            _viewModel = State(initialValue: AddRecordViewModel(dataManager: dataManager))
        case .edit(let record):
            _viewModel = State(initialValue: AddRecordViewModel(recordToEdit: record, dataManager: dataManager))
        case .newRecordForVisitedShop(let shop):
            _viewModel = State(initialValue: AddRecordViewModel(visitedShop: shop, dataManager: dataManager))
        }
    }

    var body: some View {
        AddRecordView(
            viewModel: viewModel,
            onCancel: navigation.closeEditor,
            onSaved: navigation.closeEditorAfterSaving(requestingReview:)
        )
    }
}

// MARK: - 画面の移動と、バーの見た目

private extension View {

    func recordDetailDestination(navigation: RecordTabNavigation, dataManager: CoreDataManager) -> some View {
        navigationDestination(for: NSManagedObjectID.self) { recordID in
            RecordDetailScreen(recordID: recordID, navigation: navigation, dataManager: dataManager)
        }
    }

    func recordEditor(navigation: RecordTabNavigation, dataManager: CoreDataManager) -> some View {
        modifier(RecordEditorPresenter(navigation: navigation, dataManager: dataManager))
    }

    /// ナビゲーションバーを、白い背景で、透けさせずに出す
    func appNavigationBar() -> some View {
        toolbarBackground(Color.white, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }

    /// タブバーを、白い背景で、透けさせずに出す
    func appTabBar() -> some View {
        toolbarBackground(Color.white, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
    }
}
