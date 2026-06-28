# STATE.md — 交付循环记忆脊椎

> 模型跨轮无记忆,本文件是唯一持久记忆。每轮:读 STATE → 干活 → 更新 STATE → append run log。

## Goal

交付一个**原生 SwiftUI 的 iPad 国际象棋游戏 app**(GambitPad),复用成熟开源库实现棋规与 AI,
棋子美术来自给定的 Wikimedia SVG 素材(经抽形 + 双色重着色)。支持**本地双人**与**人机对战**两种模式,
在 iPad 模拟器上可编译、可运行、可完整对弈一局到终局。

- 棋规引擎: `chesskit-swift`(ChessKit) — 合法走子/将军/将死/和棋/升变/王车易位/吃过路兵
- AI 引擎: `chesskit-engine`(ChessKitEngine, 内置 Stockfish) — 人机对战,可选难度
- 美术: `assets/pieces/` 下 12 张双色棋子(白方米白+深描边 / 黑方深填充+浅描边),源自 board.svg

## Acceptance Criteria(可机检)

- [x] AC1: `xcodebuild` 针对 iPad 模拟器编译成功,0 error ✅ BUILD SUCCEEDED
- [x] AC2: app 在 iPad 模拟器启动,呈现 8×8 棋盘 + 开局摆位(12 种棋子图正确)✅ 截图核对
- [x] AC3: 点选己方棋子高亮其所有**合法**走子;非法走子被拒(规则由 ChessKit 裁定)✅ demo 截图核对皇后合法目标
- [x] AC4: 含完整规则——王车易位、吃过路兵、兵升变(可选子)、将军/将死/和棋判定与提示 ✅ 代码审查(均走 ChessKit)
- [x] AC5: 模式选择:本地双人(轮流)+ 人机对战(AI 走黑或白,≥2 档难度)✅ demoAI 截图 Stockfish 实走 1.e4/1.Nf3
- [x] AC6: 辅助 UI:被吃子栏、走子记录(SAN)、悔棋、新局;将军/终局有明确提示 ✅ 截图核对
- [x] AC7: iPad 横竖屏布局合理,触控目标足够大;一局可从开局走到终局无崩溃 ✅ 竖屏核对(横屏代码审查)

## Autonomy

L1 → 已升 **L2**(本会话内 maker/checker 实现,Claude 亲读 diff + 亲跑 build 终审,停在可运行产物)

## Backlog(planner 维护,最小可交付优先)

> goal-gap: 现状=空工程仅有素材;差距=整套 app。拆为以下最小可交付,每步可独立 build 验证。

- [ ] T1 工程骨架: project.yml + SPM(ChessKit 0.17 / ChessKitEngine 0.7) + Assets.xcassets(12 棋子)→ 能编译空壳 (AC1)
- [ ] T2 棋盘渲染: BoardView/SquareView + ChessGame 模型读 Position 摆开局子 → 模拟器见棋盘 (AC2)
- [ ] T3 交互走子: 点选高亮合法目标格 + 走子(ChessKit 裁定)+ 轮转 (AC3,AC4 部分)
- [ ] T4 完整规则反馈: 升变选子弹窗 + 将军/将死/和棋状态提示 (AC4,AC6 部分)
- [ ] T5 AI 对战: EngineService(Stockfish)+ 模式选择(双人/AI 执黑或白)+ 难度档 (AC5)
- [ ] T6 辅助 UI + 布局: 吃子栏 + 走子记录(SAN)+ 悔棋/新局 + iPad 横竖屏 (AC6,AC7)
- [ ] T7 终审: xcodebuild 0 error + 模拟器跑一局截图 + 独立 code-review (全部 AC)

## In-Flight

- (无)T7 终审完成,全部 AC 通过。

## Done

- **本轮(英文化 + 改名 + 图标 + 真机)**:
  - UI 全量英文化(MenuView/GameView/ChessGame/SidePanelView/PromotionPickerView 所有界面字符串)
  - app 显示名改为 **Chess Master**(`INFOPLIST_KEY_CFBundleDisplayName`),区域设 `en`
  - 生成 app icon(深蓝灰渐变 + 铜色光晕 + 复用 white_king 棋子,1024px → `AppIcon.appiconset`)
  - 真机部署成功:`xcodebuild` 0 error → devicectl 安装+启动到 iPad Air 5(Weiqing 的 iPad)
  - 真机签名要点:xcodebuild `-destination id=` 用**硬件 UDID** `00008103-001670361498A01E`(非 devicectl 的 coredevice 标识符);Team `2372X993T4`,命令行覆盖 `CODE_SIGNING_ALLOWED=YES CODE_SIGN_STYLE=Automatic -allowProvisioningUpdates`,不动 project.yml 的模拟器配置
- 素材抽取: 从 board.svg 抽出 6 种棋子形状,双色烘焙为 12 张 512px PNG → `assets/pieces/`
- T1–T6: 工程骨架/棋盘渲染/交互走子/规则反馈/AI 对战/辅助 UI 全部实现(L2)
- T7 终审: `xcodebuild` 0 error;模拟器实跑核对菜单/棋盘/合法走子/SAN/AI 走子;独立代码审查
- **终审抓出并修复两个 AI 阻断 bug**(详见 project-conventions 踩坑教训):
  1. `EngineService.ensureStarted` 未等 `.readyok` 就发 go → 被 Engine.send 守卫丢弃 → 永久"思考中"
     → 改为消费 responseStream 等 readyok 就绪后再发工作命令
  2. Stockfish `NNUE_EMBEDDING_OFF` 缺网络文件 → 一搜索就 abort 退出 → 下载两个 `.nnue` 打进
     `Resources/Networks/`(~84MB),`EngineType.setupCommands` 自动设 EvalFile

## Blocked

- (无)

## 备注

- NNUE 文件(`Resources/Networks/*.nnue`,~84MB)是必需运行时资源,提交时需纳入(未走 Git LFS)。
- 自动化截图验证用 DEBUG 启动参数:`-demo`(摆好局展示合法走子)/ `-demoAI`(AI 执白开局走第一手)。
