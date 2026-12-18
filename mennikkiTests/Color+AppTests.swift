//
//  Color+AppTests.swift
//  mennikkiTests
//

import Testing
import SwiftUI
import UIKit
@testable import mennikki

/// 色の定義（Color+App）のテスト。
/// デザインガイドライン（docs/10_design/04_デザインガイドライン.md）の「カラー」と「ラーメン種類カラー」の表に書いてある数値と、
/// 同じ値であることを確かめる。色の値がうっかり変わったら気づけるようにするため
@MainActor
struct ColorAppTests {

    @Test("アプリの色が、デザインガイドラインに書いてある数値と同じである")
    func appColorsMatchDesignGuideline() {
        // ガイドラインの表と同じ順に並べる（不透明な色だけ。透ける色と、Display P3 の色は、下の別のテストで確かめる）
        let expectedColors: [(name: String, color: Color, guidelineHex: String)] = [
            ("appPrimary", .appPrimary, "#FF4B4B"),
            ("appSecondary", .appSecondary, "#1CB0F6"),
            ("appSuccess", .appSuccess, "#58CC02"),
            ("appCardBackground", .appCardBackground, "#FFFFFF"),
            ("appBackground", .appBackground, "#F7F7F7"),
            ("appText", .appText, "#3C3C3C"),
            ("appSecondaryText", .appSecondaryText, "#AFAFAF"),
            ("appBorder", .appBorder, "#E5E5E5"),
            ("appCardBorder", .appCardBorder, "#EBEBEB"),
            ("appFieldBorderOpaque", .appFieldBorderOpaque, "#95A5A6"),
            ("appSuccessShadow", .appSuccessShadow, "#328C00"),
            ("appPrimaryShadow", .appPrimaryShadow, "#B42828"),
            ("appCardEmptyStar", .appCardEmptyStar, "#DCDCDC"),
            ("appSearchFieldBackground", .appSearchFieldBackground, "#F2F2F2"),
        ]

        for expected in expectedColors {
            #expect(opaqueHex(of: expected.color) == expected.guidelineHex, "\(expected.name)")
        }
    }

    @Test("アプリのアクセントカラー（アセットカタログの AccentColor）が、デザインガイドラインのとおり appPrimary と同じ #FF4B4B である")
    func accentColorMatchesAppPrimary() throws {
        // アプリの本体のアセットカタログから読む（テストの側のバンドルには入っていない）
        let accentColor = try #require(UIColor(named: "AccentColor", in: Bundle(for: CoreDataManager.self), compatibleWith: nil))

        #expect(opaqueHex(of: Color(uiColor: accentColor)) == "#FF4B4B")
    }

    @Test("入力欄の枠の色（appFieldBorder）が、デザインガイドラインの rgba(149, 165, 166, 0.2) と同じである")
    func fieldBorderMatchesDesignGuideline() {
        #expect(rgba255(of: .appFieldBorder) == [149, 165, 166, Int((0.2 * 255).rounded())])
    }

    @Test("起動画面の背景の色（appLaunchBackground）が、デザインガイドラインの Display P3（0.922, 0.918, 0.835）と同じである")
    func launchBackgroundMatchesDesignGuideline() throws {
        let displayP3 = try #require(CGColorSpace(name: CGColorSpace.displayP3))
        let converted = try #require(UIColor(Color.appLaunchBackground).cgColor.converted(
            to: displayP3,
            intent: .defaultIntent,
            options: nil
        ))
        let components = try #require(converted.components)

        // ガイドラインは小数第 3 位まで書いているので、そこまでで比べる
        #expect(components.map { ($0 * 1000).rounded() / 1000 } == [0.922, 0.918, 0.835, 1])
    }

    @Test("ラーメンの種類の色が、デザインガイドラインに書いてある数値と同じである")
    func ramenTypeColorsMatchDesignGuideline() {
        // ガイドラインの表と同じ順に並べる
        let expectedColors: [(ramenType: RamenType, guidelineHex: String)] = [
            (.shoyu, "#D4852A"),
            (.shio, "#1CB0F6"),
            (.miso, "#F5A623"),
            (.tonkotsu, "#F08080"),
            (.niboshi, "#466496"),
            (.paitan, "#F7C59F"),
            (.tsukemen, "#E8830C"),
            (.mazemen, "#785028"),
            (.jiro, "#8B7355"),
            (.iekei, "#C0392B"),
            (.other, "#AFAFAF"),
        ]
        // 種類を足したときに、ガイドラインとこのテストに足し忘れないようにする
        #expect(expectedColors.map(\.ramenType) == RamenType.allCases)

        for expected in expectedColors {
            #expect(
                opaqueHex(of: .colorForRamenType(expected.ramenType)) == expected.guidelineHex,
                "\(expected.ramenType.rawValue)"
            )
        }
    }

    // MARK: - Helper Methods

    /// 不透明な色を、ガイドラインと同じ「#RRGGBB」の形（大文字）にする。透ける色のときは nil を返す
    private func opaqueHex(of color: Color) -> String? {
        let rgba = rgba255(of: color)
        guard rgba[3] == 255 else { return nil }
        return "#" + rgba[0..<3].map { String(format: "%02X", $0) }.joined()
    }

    /// 色の赤・緑・青・不透明度を、0〜255 の整数で返す。小数の誤差で比べられなくならないように、整数に丸める
    private func rgba255(of color: Color) -> [Int] {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return [red, green, blue, alpha].map { Int(($0 * 255).rounded()) }
    }
}
