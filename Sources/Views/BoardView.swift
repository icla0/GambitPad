import SwiftUI
import ChessKit

struct BoardView: View {
    let game: ChessGame

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let cell = side / 8

            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Theme.boardBorder)
                    .frame(width: side + 12, height: side + 12)

                VStack(spacing: 0) {
                    ForEach(displayRanks, id: \.self) { rank in
                        HStack(spacing: 0) {
                            ForEach(displayFiles, id: \.self) { file in
                                squareCell(file: file, rank: rank, size: cell)
                            }
                        }
                    }
                }
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: 2))
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // 不翻转:上=8,下=1,左=a;翻转则反向
    private var displayRanks: [Int] {
        game.boardFlipped ? Array(0...7) : Array((0...7).reversed())
    }
    private var displayFiles: [Int] {
        game.boardFlipped ? Array((0...7).reversed()) : Array(0...7)
    }

    @ViewBuilder
    private func squareCell(file: Int, rank: Int, size: CGFloat) -> some View {
        if let square = Squares.at(file: file, rank: rank) {
            let isLight = (file + rank) % 2 == 1
            let piece = game.piece(at: square)
            let isSelected = game.selectedSquare == square
            let isTarget = game.legalTargets.contains(square)
            let isLast = game.lastMove.map { $0.from == square || $0.to == square } ?? false
            let isCheck = piece?.kind == .king && piece?.color == game.checkedColor

            ZStack {
                Rectangle().fill(isLight ? Theme.lightSquare : Theme.darkSquare)

                if isLast { Rectangle().fill(Theme.lastMove) }
                if isSelected { Rectangle().fill(Theme.selection.opacity(0.55)) }
                if isCheck {
                    Rectangle()
                        .fill(RadialGradient(colors: [Theme.checkGlow.opacity(0.85), .clear],
                                             center: .center, startRadius: 2, endRadius: size * 0.7))
                }

                // 坐标标注
                coordinateLabels(file: file, rank: rank, isLight: isLight, size: size)

                if let piece {
                    Image(piece.assetName)
                        .resizable()
                        .scaledToFit()
                        .padding(size * 0.06)
                        .shadow(color: .black.opacity(0.25), radius: 1, x: 0, y: 1)
                }

                // 合法目标提示:空格圆点 / 有子时环形
                if isTarget {
                    if piece == nil {
                        Circle().fill(Theme.legalDot).frame(width: size * 0.3, height: size * 0.3)
                    } else {
                        Circle().strokeBorder(Theme.legalDot, lineWidth: size * 0.08)
                            .frame(width: size * 0.92, height: size * 0.92)
                    }
                }
            }
            .frame(width: size, height: size)
            .contentShape(Rectangle())
            .onTapGesture { game.tap(square) }
        } else {
            Color.clear.frame(width: size, height: size)
        }
    }

    @ViewBuilder
    private func coordinateLabels(file: Int, rank: Int, isLight: Bool, size: CGFloat) -> some View {
        let labelColor = (isLight ? Theme.darkSquare : Theme.lightSquare).opacity(0.9)
        let files = ["a", "b", "c", "d", "e", "f", "g", "h"]
        let bottomRank = game.boardFlipped ? 7 : 0
        let leftFile = game.boardFlipped ? 7 : 0

        VStack {
            HStack {
                if file == leftFile {
                    Text("\(rank + 1)")
                        .font(.system(size: size * 0.16, weight: .bold))
                        .foregroundStyle(labelColor)
                }
                Spacer()
            }
            Spacer()
            HStack {
                Spacer()
                if rank == bottomRank {
                    Text(files[file])
                        .font(.system(size: size * 0.16, weight: .bold))
                        .foregroundStyle(labelColor)
                }
            }
        }
        .padding(size * 0.05)
    }
}
