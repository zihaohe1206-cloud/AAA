# 用户反馈回流实现

- `tools/feedback.ps1` 追加 UTF-8 无 BOM 的反馈 JSONL，按最近修改的 `merged.json` 补来源，并提供按来源汇总。
- `tools/feedback-state.ps1` 供录入工具和排序共用汇总逻辑。同一 key 以文件里的最后一条为准，来源净票限幅到 -3 至 3。
- `tools/merge-leads.ps1` 将来源权重计入 `Score`，并将 `Feedback` 写入合并结果。任一合并身份的最新反馈为 `unwanted` 时使用 -10。保留原有排序优先级和位置参数顺序。

## Windows PowerShell 5.1 验收

两条命令均退出 0。三个实现脚本均通过 ASCII 字节检查。

- `powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-feedback.ps1` 末行
  `all 7 checks passed`
- `powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-discover.ps1` 末行
  `PASS merge-leads ranks rows seen only on skills.sh below others, but not when another source also saw the repo`

## 局限

- 自动补来源依赖归档行的 `Key`。用合并行的其他身份链接反馈时，若归档中没有该链接对应的 `Key`，可显式传入 `-Source`。
- 反馈按文件追加顺序覆盖。读取遇到损坏的 JSON 会报错，需要先修复该行。并发写入遇到文件占用时需要重试。
- PowerShell 7 验收由主导另跑。
