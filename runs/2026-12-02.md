# 2026-12-02（悉尼）

## 日报（交互会话，Claude 主导，Mac）

- **窗口**：UTC 2026-12-01 03:28:57 至 13:38:02，接上期断点。九个来源全部成功，`merged.json` 合并 82 项。第一次在 Mac 上采样：第一遍 YouTube 失败（缺 yt-dlp），`brew install yt-dlp`（2026.11.23）后按同一窗口完整重采。
- **核实**：GitHub 仓库原文（`ai-agenticlife/canary`、`dhruvil-codes/airgap`、`alphacrack/devtoli`、`tigerless-labs/autoharness`、`cathrynlavery/diagram-design`），Hacker News 讨论（50714432、50713090、50714770、50713581、50712504），网页检索（intentbench 原始出处）。Reddit 直接读取被拒，只有标题。7 条写进 `runs/2026-12-02/ledger-add.jsonl` 并已导入账本（2 条 `parked` 都带 `reopen`）。
- **入选**：canary（前 12 第 11 条）。作者用 Sonnet 4.5 跑了 120 次：3 个工具和 15 个工具都全部答对，但每个没用到的工具每次调用多约 56 token。本机对照：`claude -p "Reply with the single word ok."`，默认工具集 33,930 / 35,664 输入 token，`--tools` 7 个 7,752 / 11,014，5 个 10,027，只给 Read 4,629（Claude Code 2.1.333，Mac，scratchpad 空目录）。日报建议脚本里同时传 `--tools`，NEXT 第 13 条记下 dispatch 的对照试验。
- **落选**：Airgap（文件发到 GMI Cloud 执行，`rejected`）；devtoli（只支持 macOS/Linux，发布 3 天，`parked`）；autoharness（会装钩子，42→78 出自 HAL 论文，`parked`）；diagram-design、Draftmux（与当前方向无关，`read`）；Nightshift、GTM Skills、PrivateByte MCP 只看了标题；上期已报的 dsh、Girru、bex 没有新证据。
- **未能核实**：Reddit 帖「Writer intentbench：Opus 5.5 有 42.8% 的概率悄悄改需求」，搜不到原始评测。
- **发布**：`publish-report.ps1 -Date 2026-12-02` 第一次在 Mac 上跑，发布到 `~/Desktop/AI 技术日报.html`（桌面原来没有旧版，所以没有生成存档），桌面文件与 `reports/2026-12-02.html` 的 SHA-256 一致。
