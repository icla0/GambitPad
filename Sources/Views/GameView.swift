import SwiftUI
import ChessKit

struct GameView: View {
    let game: ChessGame
    let onExit: () -> Void

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            GeometryReader { geo in
                let landscape = geo.size.width > geo.size.height
                if landscape {
                    HStack(spacing: 20) {
                        boardColumn
                        sidePanel.frame(width: min(360, geo.size.width * 0.32))
                    }
                    .padding(20)
                } else {
                    VStack(spacing: 16) {
                        BoardView(game: game)
                            .frame(maxWidth: .infinity)
                        sidePanel
                    }
                    .padding(16)
                }
            }

            // 升变弹窗
            if let promo = game.pendingPromotion {
                Color.black.opacity(0.45).ignoresSafeArea()
                PromotionPickerView(game: game, color: promo.piece.color)
            }

            // 终局
            if game.isGameOver {
                gameOverOverlay
            }
        }
    }

    // MARK: - 横屏左栏

    private var boardColumn: some View {
        VStack(spacing: 14) {
            playerTag(top: true)
            BoardView(game: game)
            playerTag(top: false)
        }
    }

    private func playerTag(top: Bool) -> some View {
        // top 对应棋盘上方一侧;翻转后上方是白方
        let topIsWhite = game.boardFlipped
        let isWhiteSide = top ? topIsWhite : !topIsWhite
        let color: Piece.Color = isWhiteSide ? .white : .black
        let active = game.sideToMove == color && !game.isGameOver

        return HStack(spacing: 10) {
            Circle().fill(color == .white ? Theme.lightSquare : Color(red: 0.15, green: 0.13, blue: 0.11))
                .frame(width: 14, height: 14)
                .overlay(Circle().strokeBorder(Theme.panelStroke, lineWidth: 1))
            Text(labelFor(color))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(active ? Theme.textPrimary : Theme.textMuted)
            if active && game.thinking && color == game.aiColor {
                ProgressView().scaleEffect(0.7).tint(Theme.accent)
            }
            Spacer()
            CapturedTrayView(game: game, capturedColor: color == .white ? .black : .white)
                .frame(maxWidth: 160)
        }
        .padding(.horizontal, 6)
    }

    private func labelFor(_ color: Piece.Color) -> String {
        if game.mode == .vsAI {
            return color == game.aiColor ? "Computer (\(color == .white ? "White" : "Black"))" : "You (\(color == .white ? "White" : "Black"))"
        }
        return color == .white ? "White" : "Black"
    }

    // MARK: - 侧栏 / 顶栏

    private var sidePanel: some View {
        VStack(spacing: 14) {
            Panel {
                VStack(spacing: 6) {
                    Text(game.statusText)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.center)
                    if game.thinking {
                        Text("Computer is thinking…").font(.system(size: 13)).foregroundStyle(Theme.textMuted)
                    }
                }
                .frame(maxWidth: .infinity)
            }

            Panel { MoveListView(game: game) }
                .frame(maxHeight: .infinity)

            Panel {
                HStack(spacing: 12) {
                    controlButtons
                }
            }
        }
    }

    private var controlButtons: some View {
        HStack(spacing: 16) {
            iconButton("arrow.uturn.backward", "Undo") { game.undo() }
                .disabled(game.moves.isEmpty || game.thinking)
            iconButton("arrow.2.squarepath", "Flip") { game.flipBoard() }
            iconButton("plus.circle", "New") { game.newGame() }
            iconButton("house", "Menu", action: onExit)
        }
    }

    private func iconButton(_ system: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: system).font(.system(size: 18))
                Text(title).font(.system(size: 11))
            }
            .foregroundStyle(Theme.textPrimary)
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    private var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 18) {
                Text("Game Over")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Theme.textMuted)
                Text(game.resultText)
                    .font(.system(size: 34, weight: .heavy, design: .serif))
                    .foregroundStyle(Theme.textPrimary)
                HStack(spacing: 14) {
                    Button("Play Again") { game.newGame() }
                        .font(.system(size: 17, weight: .bold))
                        .padding(.vertical, 12).padding(.horizontal, 24)
                        .background(Theme.accent, in: Capsule()).foregroundStyle(.white)
                    Button("Main Menu", action: onExit)
                        .font(.system(size: 17, weight: .bold))
                        .padding(.vertical, 12).padding(.horizontal, 24)
                        .background(Theme.panel, in: Capsule()).foregroundStyle(Theme.textPrimary)
                }
                .buttonStyle(.plain)
            }
            .padding(36)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Theme.panelStroke, lineWidth: 1))
        }
    }
}
