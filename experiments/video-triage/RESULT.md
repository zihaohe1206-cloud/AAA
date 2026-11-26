# 读字幕再筛视频值不值得

2026-11-27。问题：Codex 沙箱现在能跑 `read-video.ps1`，那么筛选候选视频时先读字幕，能不能比只看标题挑出更多可复现的线索？

## 做法

- **候选**：`discover.ps1 -YouTube`，近 6 天，6 个搜索词（claude code、codex cli、AI agent skills、MCP server、agentic coding workflow、AI coding benchmark），共 49 条（[discover-youtube.json](discover-youtube.json)）。
- **抓字幕**：用 `read-video.ps1 -Lang en` 抓全部 49 条，全部成功，用时 552 秒。每条截取开头 2000 词加结尾 300 词（中位数全长 2505 词）。字幕和截取片段不进 Git，用 [build.ps1](build.ps1) 可重建。
- **盲评**：条目改用中性编号 V01–V49，按固定种子打乱，评委不能联网。每位评委开新会话跑一种条件（[judge.ps1](judge.ps1)）：
  - 只看标题和时长（[JUDGE-title.md](JUDGE-title.md)）
  - 读字幕片段（[JUDGE-tx.md](JUDGE-tx.md)）
  - 读字幕片段，用写死相关性的严标准（[JUDGE-tx2.md](JUDGE-tx2.md)）
- **评委**：Codex 用 gpt-6.2-sol low 档，另一位是无头 Claude（只给 Read、Write、Glob）。
- **计分**（[score.ps1](score.ps1)）：每种排序取前 12，用另一位评委的字幕分求和，不用自己的分给自己的排序打分。

## 结果

原标准，即只写“与编码 agent 相关”：

| 前 12 | Codex 字幕分评 | Claude 字幕分评 |
| --- | --- | --- |
| 采样原顺序（等于 merge-leads Score 顺序） | 17 / 5 条 2 分 | 12 / 2 条 2 分 |
| 只看标题 · Codex | — | 14 / 3 |
| 只看标题 · Claude | 19 / 7 | — |
| 读字幕 · Codex | — | 11 / 2 |
| 读字幕 · Claude | **21** / 9 | — |

两位评委对字幕打分一致 30/49，4 条意见相反，都是 Codex 2 分、Claude 0 分：视频剪辑、Claude 桌面版观感、128 GB 主机测速、本地模型测评。Codex 换 medium 档复判后 40/49 与 low 一致，2 分从 21 条变为 24 条，这 4 条里仍有 3 条给 2 分。分歧不是推理档造成的。

严标准，即先判相关性，列出最多 1 分和 0 分的类型：

| 前 12 | Codex 严标准评 | Claude 严标准评 |
| --- | --- | --- |
| 采样原顺序 | 14 / 2 | 12 / 2 |
| 只看标题 · Codex | — | 12 / 2 |
| 只看标题 · Claude | 16 / 4 | — |
| 读字幕 · Codex | — | **15** / 3 |
| 读字幕 · Claude | **16** / 4 | — |

一致升到 35/49，相反降到 0；Codex 的 2 分从 21 条降到 7 条，Claude 是 6 条。两位都给 2 分的只有 3 条，占 6%：

- V04 pstack 形式化验证技能：https://www.youtube.com/watch?v=bQCBfcZZj0Y
- V38 Herdo 多 agent 终端：https://www.youtube.com/watch?v=wJcYhpX_fEQ
- V42 Claude Code 实验性 code mode 对照：https://www.youtube.com/watch?v=80fV5H-Wc_4

## 结论

- **不把“先读字幕”设为每日必做。** 严标准下，读字幕比只看标题多 +3（Codex）和 +0（Claude），原标准下是 +2 和 −3，收益不稳定。成本是 49 条抓字幕约 9 分钟，加每位评委 1.5–2.5 分钟。保持现状：要引用某个视频时再用 `read-video.ps1` 读原文核对。
- **视频源整体产出低。** 本周 49 条里只有 3 条两位都给 2 分；HN 窗口的 Score 前 12 有 7–8 条 2 分。`merge-leads.ps1` 把 youtube.com 记为二手来源并减 2 分，这个排序结果合理，不改。所有视频减分相同，所以组内顺序就等于采样顺序。
- **采用严标准写法。** 写进 METHOD“盲评标准先写死相关性”。以后写评委提示词照 JUDGE-tx2.md。
- **局限**：只有一周、一种语言；字幕截取丢了中段；评委没看画面，只读字幕。两位评委 Claude 偏严、Codex 偏松，计分时交叉评分只能部分抵消这种差异。
