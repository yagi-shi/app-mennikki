//
//  FavoriteListViewController.swift
//  mennikki
//
//  Created by Claude on 2026/02/07.
//

import UIKit
import SwiftUI

/// お気に入り一覧画面（SwiftUI の FavoriteListView）を、UIKit のタブとナビゲーションの中で出すための入れ物。
/// #27 の移行中だけのつなぎで、次のことだけを受け持つ。5 つ目の子 issue で、ナビゲーションを SwiftUI にするときに消す
/// - タイトル
/// - カードを押したら、詳細画面へ進む
/// - 画面が出るたびに記録を読み直し、カードを出し直す（詳細画面でお気に入りを外したときに、一覧から消すため）
final class FavoriteListViewController: UIHostingController<FavoriteListView> {

    // MARK: - Properties

    private let viewModel: RecordListViewModel

    // MARK: - Init

    init() {
        let viewModel = RecordListViewModel(scope: .favoritesOnly)
        viewModel.load()
        self.viewModel = viewModel
        super.init(rootView: FavoriteListView(viewModel: viewModel, onSelectRecord: { _ in }))
        // カードを押したときの処理は self を使うので、super.init のあとに入れ直す
        rootView = FavoriteListView(
            viewModel: viewModel,
            onSelectRecord: { [weak self] record in self?.showDetailScreen(for: record) }
        )
        title = "お気に入り"
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Lifecycle

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.reload()
        rootView.revealTrigger += 1
    }

    // MARK: - Navigation

    private func showDetailScreen(for record: Record) {
        navigationController?.pushViewController(RecordDetailViewController(record: record), animated: true)
    }
}
