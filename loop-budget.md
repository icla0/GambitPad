# loop-budget

- max-attempts(单任务): 3
- max-files(单任务改动): 12(超出需拆任务)
- kill-switch: false
- 验证基线: `xcodebuild ... build` 必须 0 error;关键 AC 在模拟器实跑核对
