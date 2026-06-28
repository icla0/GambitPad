import SwiftUI
import ChessKit

@MainActor
@Observable
final class ChessGame {

    enum Mode: Equatable {
        case twoPlayer
        case vsAI
    }

    // 配置
    var mode: Mode = .twoPlayer
    var aiColor: Piece.Color = .black      // 仅 vsAI 用:AI 执哪方
    var aiSkill: Int = 5                    // 0...20
    var boardFlipped: Bool = false

    // 棋局状态
    private(set) var board = Board()
    private(set) var moves: [Move] = []                 // 已走着法(用于 SAN 列表)
    private(set) var capturedPieces: [Piece] = []       // 被吃的子
    private var positionHistory: [Position] = []        // 悔棋快照(每步走子前)

    // 交互状态
    private(set) var selectedSquare: Square?
    private(set) var legalTargets: [Square] = []
    private(set) var lastMove: (from: Square, to: Square)?

    // 升变待定
    var pendingPromotion: Move?
    private var promotionSnapshot: Position?

    // AI
    private let engine = EngineService()
    private(set) var thinking = false

    // MARK: - 派生

    var sideToMove: Piece.Color { board.position.sideToMove }

    func piece(at square: Square) -> Piece? { board.position.piece(at: square) }

    var isGameOver: Bool {
        switch board.state {
        case .checkmate, .draw: return true
        default: return false
        }
    }

    /// 处于将军(非将死)的一方,用于高亮王格
    var checkedColor: Piece.Color? {
        if case let .check(color) = board.state { return color }
        if case let .checkmate(color) = board.state { return color }
        return nil
    }

    var statusText: String {
        switch board.state {
        case .checkmate(let loser):
            return "Checkmate — \(loser == .white ? "Black" : "White") wins"
        case .draw(let reason):
            return "Draw — \(reasonText(reason))"
        case .check(let color):
            return "\(color == .white ? "White" : "Black") is in check"
        case .active, .promotion:
            return "\(sideToMove == .white ? "White" : "Black") to move"
        }
    }

    var resultText: String {
        switch board.state {
        case .checkmate(let loser):
            return loser == .white ? "Black wins" : "White wins"
        case .draw(let reason):
            return "Draw (\(reasonText(reason)))"
        default:
            return ""
        }
    }

    private func reasonText(_ r: Board.State.DrawReason) -> String {
        switch r {
        case .stalemate:            return "Stalemate"
        case .insufficientMaterial: return "Insufficient material"
        case .repetition:           return "Threefold repetition"
        case .fiftyMoves:           return "Fifty-move rule"
        case .agreement:            return "Agreement"
        }
    }

    /// 材料分:正数白方领先,负数黑方领先
    var materialBalance: Int {
        board.position.pieces.reduce(0) { acc, p in
            acc + (p.color == .white ? p.kind.value : -p.kind.value)
        }
    }

    var isHumanTurn: Bool {
        guard mode == .vsAI else { return true }
        return sideToMove != aiColor
    }

    // MARK: - 交互

    func tap(_ square: Square) {
        guard !isGameOver, pendingPromotion == nil, isHumanTurn, !thinking else { return }

        if let from = selectedSquare {
            if legalTargets.contains(square) {
                attemptMove(from: from, to: square)
                return
            }
            // 改选己方另一子
            if let p = piece(at: square), p.color == sideToMove {
                select(square)
            } else {
                clearSelection()
            }
        } else if let p = piece(at: square), p.color == sideToMove {
            select(square)
        }
    }

    private func select(_ square: Square) {
        selectedSquare = square
        legalTargets = board.legalMoves(forPieceAt: square)
    }

    private func clearSelection() {
        selectedSquare = nil
        legalTargets = []
    }

    private func attemptMove(from: Square, to: Square) {
        let snapshot = board.position
        guard let move = board.move(pieceAt: from, to: to) else {
            clearSelection()
            return
        }
        if case let .promotion(promo) = board.state {
            pendingPromotion = promo
            promotionSnapshot = snapshot
            clearSelection()
            return
        }
        finalize(move, snapshot: snapshot)
    }

    /// UI 选定升变子后调用
    func completePromotion(to kind: Piece.Kind) {
        guard let promo = pendingPromotion, let snapshot = promotionSnapshot else { return }
        let done = board.completePromotion(of: promo, to: kind)
        pendingPromotion = nil
        promotionSnapshot = nil
        finalize(done, snapshot: snapshot)
    }

    private func finalize(_ move: Move, snapshot: Position) {
        positionHistory.append(snapshot)
        moves.append(move)
        if case let .capture(piece) = move.result {
            capturedPieces.append(piece)
        }
        lastMove = (move.start, move.end)
        clearSelection()
        triggerAIIfNeeded()
    }

    // MARK: - AI

    func triggerAIIfNeeded() {
        guard mode == .vsAI, !isGameOver, sideToMove == aiColor, !thinking else { return }
        thinking = true
        let fen = board.position.fen
        let skill = aiSkill
        Task { [weak self] in
            guard let self else { return }
            let best = await self.engine.bestMove(fen: fen, skill: skill)
            await MainActor.run {
                self.thinking = false
                if let best { self.applyUCIMove(best) }
            }
        }
    }

    private func applyUCIMove(_ uci: String) {
        let chars = Array(uci)
        guard chars.count >= 4,
              let from = Squares.from(String(chars[0...1])),
              let to = Squares.from(String(chars[2...3])) else { return }

        let snapshot = board.position
        guard let move = board.move(pieceAt: from, to: to) else { return }

        if case let .promotion(promo) = board.state {
            let kind = chars.count >= 5 ? Piece.Kind.fromPromotionChar(chars[4]) : .queen
            let done = board.completePromotion(of: promo, to: kind)
            finalize(done, snapshot: snapshot)
        } else {
            finalize(move, snapshot: snapshot)
        }
    }

    // MARK: - 控制

    /// 悔棋:vsAI 模式撤回到上一次轮到人类(最多两步)
    func undo() {
        guard pendingPromotion == nil, !thinking else { return }
        revertOneMove()
        if mode == .vsAI, !isGameOver, sideToMove == aiColor {
            revertOneMove()
        }
        clearSelection()
    }

    private func revertOneMove() {
        guard let snapshot = positionHistory.popLast() else { return }
        board.update(position: snapshot)
        moves.removeLast()
        // 复位被吃子记录:重算更简单可靠
        recomputeCapturedFromHistory()
        lastMove = nil
    }

    private func recomputeCapturedFromHistory() {
        capturedPieces = moves.compactMap {
            if case let .capture(piece) = $0.result { return piece }
            return nil
        }
    }

    func newGame() {
        board = Board()
        moves = []
        capturedPieces = []
        positionHistory = []
        lastMove = nil
        pendingPromotion = nil
        promotionSnapshot = nil
        clearSelection()
        thinking = false
        triggerAIIfNeeded()   // 若 AI 执白,开局先走
    }

    func startNew(mode: Mode, aiColor: Piece.Color, aiSkill: Int) {
        self.mode = mode
        self.aiColor = aiColor
        self.aiSkill = aiSkill
        self.boardFlipped = (mode == .vsAI && aiColor == .white)
        newGame()
    }

    func flipBoard() { boardFlipped.toggle() }

#if DEBUG
    /// 仅供自动化截图验证:开一局并走一段含吃子的开局,选中黑后展示合法目标。
    func demoSetup() {
        startNew(mode: .twoPlayer, aiColor: .black, aiSkill: 5)
        ["e2e4", "d7d5", "e4d5", "d8d5", "b1c3"].forEach { applyUCIMove($0) }
        if let q = Squares.from("d5") { select(q) }
    }

    /// 仅供自动化验证 AC5:AI 执白,开局即由 Stockfish 走第一手(走通引擎链路)。
    func demoAISetup() {
        startNew(mode: .vsAI, aiColor: .white, aiSkill: 4)   // startNew 会触发 AI 先走
    }
#endif
}
