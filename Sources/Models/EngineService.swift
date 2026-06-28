import Foundation
import ChessKitEngine

/// 封装 Stockfish:常驻消费 responseStream,把 bestmove 经 continuation 回传给请求方。
actor EngineService {
    private var engine: Engine?
    private var started = false
    private var consumer: Task<Void, Never>?
    private var pending: CheckedContinuation<String?, Never>?
    private var readyContinuation: CheckedContinuation<Void, Never>?

    private func ensureStarted() async {
        guard !started else { return }
        let e = Engine(type: .stockfish)
        engine = e

        await e.start()
        guard let stream = await e.responseStream else { return }

        // 常驻消费者:start() 触发的初始化(uciok→readyok)与之后的 bestmove 都经此 stream 流出。
        consumer = Task { [weak self] in
            for await response in stream {
                switch response {
                case .readyok:
                    await self?.markReady()
                case let .bestmove(move, _):
                    await self?.deliver(move)
                default:
                    break
                }
            }
        }

        // 必须等引擎真正就绪(readyok → isRunning=true),否则 setoption/position/go 会在
        // Engine.send 的 isRunning 守卫处被静默丢弃,bestmove 永不返回。
        if await e.isRunning == false {
            await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                readyContinuation = cont
            }
        }
        started = true
    }

    private func markReady() {
        readyContinuation?.resume()
        readyContinuation = nil
    }

    private func deliver(_ move: String) {
        pending?.resume(returning: move)
        pending = nil
    }

    /// 返回 UCI 着法字符串(如 "e2e4" / "e7e8q"),失败返回 nil。
    /// skill: 0...20 的 Stockfish Skill Level。
    func bestMove(fen: String, skill: Int) async -> String? {
        await ensureStarted()
        guard let e = engine else { return nil }

        let clamped = max(0, min(20, skill))
        await e.send(command: .setoption(id: "Skill Level", value: String(clamped)))
        await e.send(command: .position(.fen(fen)))

        // 难度越高想得越深
        let depth = max(2, min(18, clamped + 2))

        return await withCheckedContinuation { (cont: CheckedContinuation<String?, Never>) in
            pending = cont
            Task { await e.send(command: .go(depth: depth)) }
        }
    }

    func shutdown() async {
        consumer?.cancel()
        if let e = engine { await e.stop() }
        engine = nil
        started = false
    }
}
