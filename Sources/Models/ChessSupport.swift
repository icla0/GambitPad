import Foundation
import ChessKit

// MARK: - 坐标工具(用 notation 字典稳妥构造 Square,绕开 Rank 内部 API)

enum Squares {
    private static let files = ["a", "b", "c", "d", "e", "f", "g", "h"]

    static let byNotation: [String: Square] =
        Dictionary(uniqueKeysWithValues: Square.allCases.map { ($0.notation, $0) })

    /// file: 0..7 (a..h), rank: 0..7 (1..8)
    static func at(file: Int, rank: Int) -> Square? {
        guard (0..<8).contains(file), (0..<8).contains(rank) else { return nil }
        return byNotation["\(files[file])\(rank + 1)"]
    }

    static func from(_ notation: String) -> Square? {
        byNotation[notation.lowercased()]
    }
}

// MARK: - 棋子 → 资源名 / 升变字符

extension Piece.Kind {
    /// 对应 Assets 里的资源后缀(white_xxx / black_xxx)
    var assetSuffix: String {
        switch self {
        case .pawn:   return "pawn"
        case .knight: return "knight"
        case .bishop: return "bishop"
        case .rook:   return "rook"
        case .queen:  return "queen"
        case .king:   return "king"
        }
    }

    /// 大致子力价值,用于材料分计算
    var value: Int {
        switch self {
        case .pawn:   return 1
        case .knight: return 3
        case .bishop: return 3
        case .rook:   return 5
        case .queen:  return 9
        case .king:   return 0
        }
    }

    static func fromPromotionChar(_ c: Character) -> Piece.Kind {
        switch c.lowercased() {
        case "q": return .queen
        case "r": return .rook
        case "b": return .bishop
        case "n": return .knight
        default:  return .queen
        }
    }
}

extension Piece {
    var assetName: String {
        "\(color == .white ? "white" : "black")_\(kind.assetSuffix)"
    }
}
