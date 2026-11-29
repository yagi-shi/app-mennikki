//
//  RecordListViewController.swift
//  mennikki
//
//  Created by Claude on 2026/02/07.
//

import UIKit
import SwiftUI

/// 記録一覧画面（SwiftUI の RecordListView）を、UIKit のタブとナビゲーションの中で出すための入れ物。
/// #27 の移行中だけのつなぎで、次のことだけを受け持つ。5 つ目の子 issue で、ナビゲーションを SwiftUI にするときに消す
/// - タイトルと、ナビゲーションバーの見た目（検索欄とつなげて見せるために、バーの下の線を消す）
/// - カードを押したら、詳細画面へ進む
/// - ＋ボタンを押したら、新規記録の画面を開く
/// - ほかの画面へ移るときに、キーボードを閉じる
final class RecordListViewController: UIHostingController<RecordListView> {

    // MARK: - Init

    init() {
        let viewModel = RecordListViewModel(scope: .allRecords)
        viewModel.load()
        super.init(rootView: RecordListView(viewModel: viewModel, onSelectRecord: { _ in }, onAdd: {}))
        // ボタンを押したときの処理は self を使うので、super.init のあとに入れ直す
        rootView = RecordListView(
            viewModel: viewModel,
            onSelectRecord: { [weak self] record in self?.showDetailScreen(for: record) },
            onAdd: { [weak self] in self?.showAddScreen() }
        )
        setupNavigationBar()
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        view.endEditing(true)
    }

    // MARK: - Setup

    private func setupNavigationBar() {
        title = "記録"
        navigationItem.largeTitleDisplayMode = .never

        // 検索欄と一体化して見せるため、ナビゲーションバーの下の線を消す
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .white
        appearance.titleTextAttributes = [
            .font: UIFont.appNavigationTitle,
            .foregroundColor: UIColor.appText
        ]
        appearance.shadowColor = .clear
        navigationItem.standardAppearance = appearance
        navigationItem.scrollEdgeAppearance = appearance
        navigationItem.compactAppearance = appearance
    }

    // MARK: - Navigation

    private func showDetailScreen(for record: Record) {
        navigationController?.pushViewController(RecordDetailViewController(record: record), animated: true)
    }

    private func showAddScreen() {
        present(AddRecordViewController(), animated: true)
    }
}
