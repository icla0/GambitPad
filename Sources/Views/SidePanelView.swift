import SwiftUI
import ChessKit

struct CapturedTrayView: View {
    let game: ChessGame
    /// true: 显示被吃掉的黑子(白方战果);false: 被吃掉的白子
    let capturedColor: Piece.Color

    private var pieces: [Piece] {
        game.capturedPieces.filter { $0.color == capturedColor }
            .sorted { $0.kind.value > $1.kind.value }
    }

    private var advantage: Int {
        // 对手相对己方的材料领先
        let bal = game.materialBalance
        return capturedColor == .black ? max(0, bal) : max(0, -bal)
    }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(pieces.enumerated()), id: \.offset) { _, p in
                Image(p.assetName).resizable().scaledToFit().frame(height: 22)
            }
            if advantage > 0 {
                Text("+\(advantage)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textMuted)
                    .padding(.leading, 2)
            }
            Spacer(minLength: 0)
        }
        .frame(height: 26)
    }
}

struct MoveListView: View {
    let game: ChessGame

    private var rows: [(number: Int, white: String, black: String?)] {
        var result: [(Int, String, String?)] = []
        let sans = game.moves.map { $0.san }
        var i = 0
        var number = 1
        while i < sans.count {
            let white = sans[i]
            let black = (i + 1 < sans.count) ? sans[i + 1] : nil
            result.append((number, white, black))
            number += 1
            i += 2
        }
        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Move History")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.textMuted)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(rows, id: \.number) { row in
                            HStack(spacing: 6) {
                                Text("\(row.number).")
                                    .foregroundStyle(Theme.textMuted)
                                    .frame(width: 26, alignment: .trailing)
                                Text(row.white).foregroundStyle(Theme.textPrimary)
                                    .frame(width: 60, alignment: .leading)
                                if let black = row.black {
                                    Text(black).foregroundStyle(Theme.textPrimary)
                                        .frame(width: 60, alignment: .leading)
                                }
                                Spacer(minLength: 0)
                            }
                            .font(.system(size: 14, design: .rounded).monospacedDigit())
                            .id(row.number)
                        }
                    }
                    .padding(.trailing, 4)
                }
                .onChange(of: game.moves.count) {
                    if let last = rows.last { withAnimation { proxy.scrollTo(last.number, anchor: .bottom) } }
                }
            }
        }
    }
}

/// 圆角面板容器
struct Panel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(14)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.panelStroke, lineWidth: 1))
    }
}
