//
//  ShopToVisitListViewModel.swift
//  mennikki
//

import Foundation
import CoreData
import Observation
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.mennikki", category: "ShopToVisitList")

/// 行きたいお店の一覧の ViewModel。
/// 行きたいお店の取り出し、追加、店名の変更、削除と、店名の確かめ、店名を入れるシートの開け閉めと入れた文字を受け持つ。画面の部品は扱わない。
/// 行ったお店を記録するときに、そのお店を消すのは、記録と同じ保存で行う（AddRecordViewModel）
@Observable
final class ShopToVisitListViewModel {

    /// 店名のエラー。保存しなかった理由
    enum StoreNameError: Equatable {
        case empty
        case tooLong

        /// 記録の店舗名のエラーと同じ文言にする
        var message: String {
            switch self {
            case .empty: return AddRecordViewModel.ValidationError.storeNameEmpty.message
            case .tooLong: return AddRecordViewModel.ValidationError.storeNameTooLong.message
            }
        }
    }

    enum SaveResult: Equatable {
        case saved
        /// 店名に問題があるので、保存しなかった
        case invalid(StoreNameError)
        /// 保存できなかった（ストアを開けていないときなど）
        case failed
    }

    /// 店名を入れるシートで行うこと
    enum NameSheet: Hashable, Identifiable {
        case add
        case rename(ShopToVisit)

        var id: Self { self }
    }

    // MARK: - 画面に出す値

    /// 一覧に出す行きたいお店。新しく足したものが先
    private(set) var shops: [ShopToVisit] = []

    /// 開いている、店名を入れるシート。nil なら開いていない。
    /// キャンセルのボタンと、シートを下に動かして閉じたときは、画面がこの値を nil にする
    var nameSheet: NameSheet?
    /// 追加のシートに入っている文字。追加できたときだけ消す（キャンセルや、エラーのあとに開き直しても、打ち直さずに済むように）
    var newStoreNameText = ""
    /// 店名を直すシートに入っている文字。シートを開くときに、今の店名を入れる
    var renamedStoreNameText = ""

    // MARK: - Properties

    @ObservationIgnored private let dataManager: CoreDataManager
    @ObservationIgnored private var fetchedResultsController: NSFetchedResultsController<ShopToVisit>?
    @ObservationIgnored private let changeReceiver = FetchedResultsChangeReceiver()
    /// 追加できたので、シートが閉じ終わったら、追加のシートの文字を消すか
    @ObservationIgnored private var shouldClearNewStoreNameTextOnDismiss = false

    /// - Parameter dataManager: 読み書きに使う。テストでインメモリのものを渡せるように、外から受け取る
    init(dataManager: CoreDataManager = .shared) {
        self.dataManager = dataManager
    }

    // MARK: - 取り出し

    /// 行きたいお店を取り出し、追加・変更・削除を見つけて一覧を更新するようにする
    func load() {
        guard let context = dataManager.viewContext else { return }

        let fetchRequest: NSFetchRequest<ShopToVisit> = ShopToVisit.fetchRequest()
        fetchRequest.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]

        let controller = NSFetchedResultsController(
            fetchRequest: fetchRequest,
            managedObjectContext: context,
            sectionNameKeyPath: nil,
            cacheName: nil
        )
        changeReceiver.onChange = { [weak self] in
            guard let self else { return }
            // 店名を変えたときは、並びと件数が同じまま、中身だけが変わる。
            // shops に同じ並びを入れても @Observable は知らせないので、ここでは必ず知らせる
            self.withMutation(keyPath: \.shops) {
                self.shops = controller.fetchedObjects ?? []
            }
        }
        controller.delegate = changeReceiver
        fetchedResultsController = controller

        do {
            try controller.performFetch()
        } catch {
            logger.error("Error fetching shops to visit: \(error.localizedDescription, privacy: .public)")
        }
        shops = controller.fetchedObjects ?? []
    }

    // MARK: - 追加・変更・削除

    func add(storeName: String) -> SaveResult {
        let trimmedStoreName = Self.trimmed(storeName)
        if let error = Self.validate(trimmedStoreName) { return .invalid(error) }

        return dataManager.createShopToVisit(storeName: trimmedStoreName) != nil ? .saved : .failed
    }

    func rename(_ shop: ShopToVisit, to storeName: String) -> SaveResult {
        let trimmedStoreName = Self.trimmed(storeName)
        if let error = Self.validate(trimmedStoreName) { return .invalid(error) }

        return dataManager.updateShopToVisit(shop, storeName: trimmedStoreName) ? .saved : .failed
    }

    /// 消す。スワイプの削除と、チェックで「記録せずに消す」を選んだときに使う
    /// - Returns: 保存できたら true
    func delete(_ shop: ShopToVisit) -> Bool {
        dataManager.deleteShopToVisit(shop)
    }

    // MARK: - 店名を入れるシート

    /// ＋ボタンを押したとき。追加のシートを開く（前に入れた文字が残っていれば、その文字のまま）
    func startAdding() {
        // 開いている途中に、ボタンがもう一度押されても、開き直さない
        guard nameSheet == nil else { return }

        nameSheet = .add
    }

    /// 店名を押したとき。今の店名を入れて、店名を直すシートを開く
    func startRenaming(_ shop: ShopToVisit) {
        // 開いている途中に押されても、開いているシートの文字を変えない
        guard nameSheet == nil else { return }

        renamedStoreNameText = shop.storeName ?? ""
        nameSheet = .rename(shop)
    }

    /// シートの保存のボタンを押したとき。保存できたら、シートを閉じる。
    /// 保存しなかったときと、保存できなかったときは、シートと入れた文字を残す
    /// - Returns: 保存した結果。シートがもう閉じているとき（閉じる途中に、もう一度押されたとき）は、何もせずに nil
    func saveNameSheet() -> SaveResult? {
        guard let openSheet = nameSheet else { return nil }

        let result: SaveResult
        switch openSheet {
        case .add:
            result = add(storeName: newStoreNameText)
        case .rename(let shop):
            result = rename(shop, to: renamedStoreNameText)
        }
        if result == .saved {
            shouldClearNewStoreNameTextOnDismiss = (openSheet == .add)
            nameSheet = nil
        }
        return result
    }

    /// シートが閉じ終わったとき。追加できて閉じたときだけ、追加のシートの文字を消す。
    /// 閉じる途中に消すと、下りていくシートの入力欄が空に見えるので、閉じ終わってから消す
    func nameSheetDidDismiss() {
        guard shouldClearNewStoreNameTextOnDismiss else { return }

        newStoreNameText = ""
        shouldClearNewStoreNameTextOnDismiss = false
    }

    // MARK: - 店名の確かめ

    private static func trimmed(_ storeName: String) -> String {
        storeName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 前後の空白を除いた店名を確かめる。長さの上限は、記録の店舗名と同じ
    private static func validate(_ trimmedStoreName: String) -> StoreNameError? {
        if trimmedStoreName.isEmpty { return .empty }
        if trimmedStoreName.count > AddRecordViewModel.maxStoreNameLength { return .tooLong }
        return nil
    }
}
