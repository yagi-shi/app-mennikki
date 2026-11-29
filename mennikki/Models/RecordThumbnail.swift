//
//  RecordThumbnail.swift
//  mennikki
//

import UIKit
import ImageIO
import CoreData

/// 一覧のカードに出す、写真の縮小版（サムネイル）を作り、キャッシュに入れておく。
/// 縮小版を作るのは時間がかかるので、一度作ったものは、すべてのカードで共有するキャッシュから出す
enum RecordThumbnail {

    /// 縮小版の長辺の長さ（pt）。画面の倍率をかけた px で作る
    nonisolated static let maxLength: CGFloat = 300

    private static let cache = NSCache<NSString, UIImage>()

    /// キャッシュにある縮小版を返す。なければ nil
    static func cachedImage(for recordID: NSManagedObjectID) -> UIImage? {
        cache.object(forKey: cacheKey(for: recordID))
    }

    /// 記録の縮小版を返す。キャッシュになければ、写真のデータから作ってキャッシュに入れる
    static func image(for recordID: NSManagedObjectID, photoData: Data, displayScale: CGFloat) async -> UIImage? {
        if let cachedImage = cachedImage(for: recordID) {
            return cachedImage
        }
        guard let image = await makeImage(from: photoData, displayScale: displayScale) else { return nil }
        // 作っている間に取り消されたとき（写真が差し替えられたときや、カードが画面から消えたとき）は、キャッシュに入れない。
        // 差し替える前の写真の縮小版が、差し替えたあとのキャッシュに残らないようにするため
        guard !Task.isCancelled else { return nil }
        cache.setObject(image, forKey: cacheKey(for: recordID))
        return image
    }

    /// 記録の縮小版を、キャッシュから消す。写真を差し替えたときに呼ぶ
    static func removeCachedImage(for record: Record) {
        cache.removeObject(forKey: cacheKey(for: record.objectID))
    }

    /// 写真のデータから、長辺が maxLength（pt）に画面の倍率をかけた px までの縮小版を作る。
    /// 写真の向きの情報を反映する。写真全体を読み込まずに縮めてメモリを節約し、メインスレッドの外で行う
    @concurrent
    nonisolated static func makeImage(from photoData: Data, displayScale: CGFloat) async -> UIImage? {
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithData(photoData as CFData, sourceOptions as CFDictionary) else { return nil }
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxLength * displayScale,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
            return UIImage(data: photoData)
        }
        return UIImage(cgImage: cgImage)
    }

    private static func cacheKey(for recordID: NSManagedObjectID) -> NSString {
        recordID.uriRepresentation().absoluteString as NSString
    }
}
