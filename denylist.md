# denylist — 循环绝不自动编辑/触碰的路径

- 任何 secrets / API key / 证书 / 签名 profile
- 代码签名与 Team ID 相关配置(保持模拟器无签名运行)
- `board.svg`(原始素材,只读不改;派生资源写入 assets/)
- 已通过验收并提交的代码:改动需走新任务,不静默重写

# 强制人工闸门(无论 verifier 结论)
- 引入第 3 个新依赖之外的依赖
- 同一任务连续失败 3 次 → Blocked,转人工
