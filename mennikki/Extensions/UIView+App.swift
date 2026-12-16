//
//  UIView+App.swift
//  mennikki
//
//  Created by Claude on 2026/02/11.
//

import UIKit

// 種類の色（UIKit の定義）。画面では、SwiftUI の定義（Color+App.swift）を使う。
// Color+AppTests で、SwiftUI の定義と同じ値かを確かめるために残し、#27 で UIKit の画面がなくなったときに消す
extension UIColor {
    /// RamenTypeに対応したカラー
    static func colorForRamenType(_ type: RamenType) -> UIColor {
        switch type {
        case .shoyu:    return UIColor(red: 212/255, green: 133/255, blue: 42/255,  alpha: 1) // amber
        case .shio:     return UIColor(red: 28/255,  green: 176/255, blue: 246/255, alpha: 1) // blue
        case .miso:     return UIColor(red: 245/255, green: 166/255, blue: 35/255,  alpha: 1) // yellow-amber
        case .tonkotsu: return UIColor(red: 240/255, green: 128/255, blue: 128/255, alpha: 1) // light coral
        case .niboshi:  return UIColor(red: 70/255,  green: 100/255, blue: 150/255, alpha: 1) // dark navy
        case .paitan:   return UIColor(red: 247/255, green: 197/255, blue: 159/255, alpha: 1) // warm cream
        case .tsukemen: return UIColor(red: 232/255, green: 131/255, blue: 12/255,  alpha: 1) // orange
        case .mazemen:  return UIColor(red: 120/255, green: 80/255,  blue: 40/255,  alpha: 1) // dark brown
        case .jiro:     return UIColor(red: 139/255, green: 115/255, blue: 85/255,  alpha: 1) // tan brown
        case .iekei:    return UIColor(red: 192/255, green: 57/255,  blue: 43/255,  alpha: 1) // deep red
        case .other:    return UIColor(red: 175/255, green: 175/255, blue: 175/255, alpha: 1) // gray
        }
    }

    /// RamenTypeのタグ背景カラー（パステル）
    static func tagColorForRamenType(_ type: RamenType) -> UIColor {
        return colorForRamenType(type).withAlphaComponent(0.15)
    }
}
