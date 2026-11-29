//
//  RecordCardContent.swift
//  mennikki
//

import Foundation
import CoreData
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.mennikki", category: "RecordCard")

/// 一覧のカードに出す値。記録から作る。画面の部品や色は扱わない
struct RecordCardContent: Equatable {
    /// サムネイルのキャッシュを、記録ごとに分けるために使う
    let recordID: NSManagedObjectID
    let storeName: String
    /// 記録の種類。定義にない値のときは「その他」
    let ramenType: RamenType
    /// 出す評価。評価がない（0 の）ときは nil
    let ratingToShow: Int?
    let isFavorite: Bool
    let photoData: Data?

    /// 読み上げのラベル（「店名、種類」）
    var accessibilityLabel: String {
        "\(storeName)、\(ramenType.rawValue)"
    }

    init(record: Record) {
        recordID = record.objectID
        storeName = record.storeName ?? ""
        ramenType = Self.ramenType(fromRawValue: record.ramenType ?? "")
        ratingToShow = record.rating > 0 ? Int(record.rating) : nil
        isFavorite = record.isFavorite
        photoData = record.photo
    }

    private static func ramenType(fromRawValue rawValue: String) -> RamenType {
        if let ramenType = RamenType(rawValue: rawValue) {
            return ramenType
        }
        logger.warning("不明なラーメン種類: \"\(rawValue, privacy: .public)\" → .other にフォールバック")
        return .other
    }
}
