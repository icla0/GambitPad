---
name: project-conventions
description: GambitPad(iPad 国际象棋)项目约定 — 构建/测试命令、框架、规范、踩坑教训
---

# GambitPad 项目约定

## 技术栈
- SwiftUI, iOS/iPadOS 17+, Swift 6
- 工程由 `xcodegen`(project.yml)生成,**不手改 .xcodeproj**(改 project.yml 后 `xcodegen generate`)
- 依赖(SPM):
  - `chesskit-swift` → product `ChessKit`(棋规)
  - `chesskit-engine` → product `ChessKitEngine`(Stockfish AI)
- 美术资源: `assets/pieces/*.png` 已生成,导入 `Assets.xcassets`

## 构建 / 运行命令
```bash
# 生成工程
xcodegen generate
# 编译(iPad 模拟器)
xcodebuild -project GambitPad.xcodeproj -scheme GambitPad \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  -derivedDataPath build build | xcbeautify 2>/dev/null || \
xcodebuild -project GambitPad.xcodeproj -scheme GambitPad \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' build
# 安装+启动到模拟器并截图见 README

# 真机构建 + 安装(iPad Air 5 / Team 2372X993T4)
xcodebuild -project GambitPad.xcodeproj -scheme GambitPad \
  -destination 'id=00008103-001670361498A01E' -derivedDataPath build-device \
  -allowProvisioningUpdates DEVELOPMENT_TEAM=2372X993T4 CODE_SIGN_STYLE=Automatic \
  CODE_SIGNING_REQUIRED=YES CODE_SIGNING_ALLOWED=YES build
xcrun devicectl device install app --device 724E985F-8840-53CD-AF2C-D13F637AC92C \
  build-device/Build/Products/Debug-iphoneos/GambitPad.app
xcrun devicectl device process launch --device 724E985F-8840-53CD-AF2C-D13F637AC92C com.maxbao.gambitpad
```
- **真机两套 ID 别混**:xcodebuild `-destination id=` 用**硬件 UDID**(`xcodebuild -showdestinations` 里的
  `00008103-...`);devicectl 安装/启动用 **coredevice 标识符**(`devicectl list devices` 里的 `724E985F-...`)。
  用错会报 "Unable to find a device matching the destination"(且会拿旧 build-device 的 stale .app 误导)。
- 真机签名走命令行覆盖(不改 project.yml 的模拟器 `CODE_SIGNING_ALLOWED: NO`):
  `DEVELOPMENT_TEAM=2372X993T4 CODE_SIGN_STYLE=Automatic CODE_SIGNING_ALLOWED=YES -allowProvisioningUpdates`。

## 规范
- 状态用 `@Observable`(Swift 5.9+ Observation)或 ObservableObject;视图轻、逻辑入 ViewModel
- 棋规裁定**一律走 ChessKit**,不自己实现合法性(复用优先于自造)
- AI 走子异步,不阻塞主线程;引擎调用包在 actor/async
- 坐标系明确:内部用 ChessKit 的 Square,UI 渲染时按是否翻转棋盘映射

## 踩坑教训(随时补)
- board.svg 是**水平镜像**且白黑两方画法相同(图示集),不能直接当对战棋子 → 已抽形重着色
- ChessKit / ChessKitEngine 的具体 API 以拉取的 README/源码为准,**不靠记忆猜 API**
- **ChessKitEngine 的 Stockfish 编译时 `NNUE_EMBEDDING_OFF`,不内嵌网络**。必须把两个 `.nnue`
  文件打进 app bundle,引擎才能搜索,否则**一收到 `go` 就 C++ 端 abort 整个进程**(表现为
  app 直接退出回桌面、无 Swift 崩溃报告)。所需文件(放 `Resources/Networks/`,共 ~84MB):
  - `nn-1111cefa1111.nnue`(EvalFile,大网)`nn-37f18f62d772.nnue`(EvalFileSmall,小网)
  - 下载: `curl -sL -o <名> https://tests.stockfishchess.org/api/nn/<名>`
  - `EngineType.setupCommands` 用 `Bundle.main.url(forResource:withExtension:"nnue")` 自动设
    `EvalFile`,文件在 bundle 即可,不必手动 setoption。
- **`Engine.start()` 不等就绪就返回**:`isRunning` 要等 messenger 异步收到 `.readyok` 才置 true,
  而 `Engine.send` 对非 `.uci/.isready` 命令有 `guard isRunning` 守卫——**就绪前发的
  setoption/position/go 会被静默丢弃**,bestmove 永不返回(表现为"思考中…"永久卡住)。
  → `EngineService.ensureStarted` 必须消费 responseStream 等到 `.readyok` 再发工作命令。

## API 速查(已核对源码 master)

### ChessKit
```swift
var board = Board()                               // 标准开局; Board(position: Position)
board.position: Position
board.state: Board.State   // .active / .promotion(move:Move) / .check(color:) / .checkmate(color:) / .draw(reason:)
@discardableResult board.move(pieceAt: Square, to: Square) -> Move?   // mutating
board.completePromotion(of: Move, to: Piece.Kind) -> Move             // 升变定子后调用
board.canMove(pieceAt:to:) -> Bool
board.legalMoves(forPieceAt: Square) -> [Square]
// Position
position.piece(at: Square) -> Piece?
position.pieces: [Piece];  position.sideToMove: Piece.Color;  position.fen: String;  Position(fen:)? 失败可选
// Square: enum + CaseIterable; .notation:String; .file:File(.number 1-8); .rank:Rank
//   稳妥构造: 用 Square.allCases 建 [notation: Square] 字典按 "e4" 查
// Piece: .color(.white/.black,.opposite) .kind(.pawn/.knight/.bishop/.rook/.queen/.king) .square
// Move: .start .end .piece .san:String .promotedPiece:Piece? .result(.move/.capture(Piece)/.castle)
```
升变流程: `move()` 后若 `board.state == .promotion(let m)` → 弹选子 → `completePromotion(of:m,to:kind)`。

### ChessKitEngine (Stockfish, 全 async)
```swift
let engine = Engine(type: .stockfish)
await engine.start()                                   // start(coreCount:multipv:) async
await engine.send(command: .ucinewgame)
await engine.send(command: .setoption(id:"Skill Level", value:"5"))   // 0..20 难度
await engine.send(command: .position(.fen(fen)))       // 或 .position(.startpos, moves:[...])
await engine.send(command: .go(depth: 8))              // go(...,depth:,movetime:,...) 多参数
for await r in await engine.responseStream! {          // AsyncStream<EngineResponse>
  if case let .bestmove(move, _) = r { /* move 是 UCI "e2e4"/"e7e8q" */ break }
}
await engine.stop()
```
bestmove UCI 解析: from=move[0..2], to=move[2..4], 第5位若有=升变子(q/r/b/n)。
responseStream 单消费者:用一个常驻 Task 迭代,经 continuation 把 bestmove 回传给请求方。
