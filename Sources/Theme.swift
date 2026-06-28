import SwiftUI

enum Theme {
    // 棋盘
    static let lightSquare = Color(red: 0.92, green: 0.89, blue: 0.79)   // 暖米
    static let darkSquare  = Color(red: 0.45, green: 0.56, blue: 0.38)   // 鼠尾草绿
    static let boardBorder = Color(red: 0.20, green: 0.17, blue: 0.13)

    // 背景
    static let bgTop    = Color(red: 0.14, green: 0.16, blue: 0.20)
    static let bgBottom = Color(red: 0.08, green: 0.09, blue: 0.12)
    static var background: LinearGradient {
        LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
    }

    // 高亮
    static let selection   = Color(red: 0.98, green: 0.80, blue: 0.30)
    static let legalDot    = Color(red: 0.10, green: 0.10, blue: 0.10).opacity(0.32)
    static let lastMove    = Color(red: 0.98, green: 0.85, blue: 0.40).opacity(0.45)
    static let checkGlow   = Color(red: 0.90, green: 0.26, blue: 0.24)

    // 面板
    static let panel       = Color.white.opacity(0.06)
    static let panelStroke = Color.white.opacity(0.10)
    static let textPrimary = Color.white.opacity(0.92)
    static let textMuted   = Color.white.opacity(0.55)
    static let accent      = Color(red: 0.78, green: 0.52, blue: 0.36)
}
