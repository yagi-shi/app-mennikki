//
//  TemporaryStore.swift
//  mennikkiTests
//

import Foundation

/// テストで使う、一時フォルダの中のストアのファイル。
/// 開けなかったときの動きを、本番の保存先を使わずに確かめるために使う
enum TemporaryStore {

    /// テストごとの一時フォルダの中の、まだ作られていないストアの場所
    static func makeURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("mennikki.sqlite")
    }

    /// データベースではない中身のファイルを、一時フォルダのストアの場所に置く。
    /// 空のファイルは SQLite が新しいデータベースとして扱うので、中身のあるファイルにする
    static func makeBrokenFile() throws -> URL {
        let storeURL = try makeURL()
        let brokenContent = String(repeating: "これはデータベースではありません。", count: 100)
        try Data(brokenContent.utf8).write(to: storeURL)
        return storeURL
    }

    /// ストアのファイルの読み書きの許可を、外したり戻したりする。
    /// 端末のロック中に、データの保護でファイルを読めない状態は、テストでは作れないので、その代わりに使う
    static func setAccessible(_ isAccessible: Bool, at storeURL: URL) throws {
        // 0o644 は、持ち主が読み書きでき、ほかの人は読める。0o000 は、誰も読み書きできない
        let permissions = isAccessible ? 0o644 : 0o000
        try FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: storeURL.path)
    }

    /// フォルダの中にあるファイルの名前
    static func fileNames(in directory: URL) throws -> Set<String> {
        Set(try FileManager.default.contentsOfDirectory(atPath: directory.path))
    }

    /// `makeURL()` で作った一時フォルダを、中身ごと消す
    static func removeDirectory(of storeURL: URL) {
        try? FileManager.default.removeItem(at: storeURL.deletingLastPathComponent())
    }
}
