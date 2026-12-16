//
//  RecordThumbnailTests.swift
//  mennikkiTests
//

import Testing
import UIKit
import ImageIO
import UniformTypeIdentifiers
@testable import mennikki

/// RecordThumbnail のテスト。一覧のカードに出す、写真の縮小版の大きさと向きを確かめる
@MainActor
struct RecordThumbnailTests {

    @Test("長辺が 300pt 分より大きい写真は、縦横の比を保って、長辺が 300pt 分（画面の倍率をかけた px）になる")
    func shrinksPhotoToMaxLengthTimesDisplayScale() async throws {
        let photoData = try makeJPEGData(width: 1600, height: 1200)

        let thumbnail = try #require(await RecordThumbnail.makeImage(from: photoData, displayScale: 3))

        #expect(pixelSize(of: thumbnail) == CGSize(width: 900, height: 675))
    }

    @Test("写真に向きの情報があれば、縮小版は、その向きに回した縦横になる")
    func appliesOrientationOfPhoto() async throws {
        // 横長に保存し、「90 度回して見せる」という向きの情報を付けた写真（縦向きで撮った写真と同じ形）
        let photoData = try makeJPEGData(width: 1600, height: 1200, orientation: .right)

        let thumbnail = try #require(await RecordThumbnail.makeImage(from: photoData, displayScale: 1))

        #expect(pixelSize(of: thumbnail) == CGSize(width: 225, height: 300))
    }

    // MARK: - Helper Methods

    /// 指定した大きさ（px）の、1 色で塗った写真の JPEG のデータを作る。向きの情報も付けられる
    private func makeJPEGData(width: Int, height: Int, orientation: CGImagePropertyOrientation = .up) throws -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
        let cgImage = try #require(image.cgImage)

        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        let properties: [CFString: Any] = [kCGImagePropertyOrientation: orientation.rawValue]
        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
        try #require(CGImageDestinationFinalize(destination))
        return data as Data
    }

    /// 写真の大きさを、pt ではなく px で返す
    private func pixelSize(of image: UIImage) -> CGSize {
        CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
    }
}
