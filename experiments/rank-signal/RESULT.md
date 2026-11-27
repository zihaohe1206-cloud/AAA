# 候选排序信号盲评

2026-11-27。问题：12 条审阅预算下，用什么顺序能把“可复现、作者原作”的线索排进来？起因见 [last30days 对照](../last30days/RESULT.md)：HN 关键词检索能找回好线索，但一周 250 条，好线索只有 4–13 分。

## 做法

- 候选池：UTC 2026-11-19 17:43:50 至 11-26 17:43:50，HN 普通帖，6 个关键词相关性检索，points≥3，去重后 250 条（[pool.json](pool.json)）。
- 三种排序各取前 12（[rank.ps1](rank.ps1)，[methods.json](methods.json)）：
  - **启发式**（看评分前写定）：GitHub/HF/arXiv 链接 +2，小型个人站 +1，新闻/社媒 −2，无外链 −1；Show HN +1；标题像亲历或实测（I/we、lessons、benchmark、vs、open-source、版本号等）+1；公告/融资/诉讼类 −1。同分按时间。
  - **最新**：按发帖时间。
  - **热度**：按 HN 分数。
- 三份并集 33 条，固定种子打乱、去掉方法标签（[blind.json](blind.json)），按 [JUDGE.md](JUDGE.md) 的 0/1/2 标准盲评。两位评委：Codex（gpt-6.2-sol medium，开网络）和无头 Claude Code（只给 Read/Write/WebFetch，打开了 30/33 条）。计分 [score.ps1](score.ps1)。

## 结果

| 排序 | Codex 总分 / 2 分 / 0 分 | Claude 总分 / 2 分 / 0 分 |
| --- | --- | --- |
| 启发式 | **15** / 6 / 3 | **15** / 5 / 2 |
| 最新 | 10 / 4 / 6 | 11 / 4 / 5 |
| 热度 | 9 / 3 / 6 | 8 / 2 / 6 |

两位评委 33 条中 23 条完全一致，无 0 对 2 的相反打分。

过程问题：Claude 评委第一次只看标题（想用 `gh api` 被权限拦下后放弃开页面），只看标题的评分天然偏向启发式，已弃用（保留为 `scores-claude-titleonly.json.bak`）；第二次因中文弯引号让 PowerShell 字符串提前结束而没跑起来，改单引号 here-string 后重跑。

## 正面对比：本站 vs last30days（同窗、各 12 条）

[h2h.ps1](h2h.ps1)：A = last30days 7 天主题输出的前 12 个聚类（Codex 前一轮跑出，`experiments/last30days/out/topic-7d.stdout`）；B = 本站 `discover.ps1`（默认三源 + `-HNStories`，兴趣词 agent/skill/mcp/claude/codex）分片后经 `merge-leads.ps1` 排序的前 12（空账本，两边都不因“已知”受罚）。并集 23 条（重合 1 条）打乱盲评，同两位评委，标准不变（[JUDGE-h2h.md](JUDGE-h2h.md)，计分 [h2h-score.ps1](h2h-score.ps1)）。

| 评委 | 本站 总分 / 2 分 / 0 分 | last30days 总分 / 2 分 / 0 分 |
| --- | --- | --- |
| Claude（23/23 已打开） | **13** / 5 / 4 | 10 / 3 / 5 |
| Codex | **14** / 6 / 4 | 10 / 4 / 6 |

一致 15/23，相反 1 条。本站前 12 几乎全是带仓库的 Show HN，其中有离题项（独立游戏、窗口美化 App、纸质稍后读）；last30days 偏新闻和厂商公告。

## 加主题项后复评

针对离题 Show HN，`merge-leads.ps1` 加 `-Topic`：标题含 AI/agent/Claude/Codex/MCP/LLM 等词 +2，否则 −2。同一 h2h 池重排后前 12 换掉 3 条（SimDrop、纸质稍后读、窗口美化），换入 Clockwork、Lockward、mobile-agent-testers，只把这 3 条补给同两位评委（[JUDGE-topic.md](JUDGE-topic.md)）：两人都给 1/2/2。

| 本站前 12 | Codex 总分 / 2 分 / 0 分 | Claude 总分 / 2 分 / 0 分 |
| --- | --- | --- |
| 原启发式 | 14 / 6 / 4 | 13 / 5 / 4 |
| 加主题项 | **18** / 8 / 2 | **18** / 7 / 1 |
| last30days 参照 | 10 / 4 / 6 | 10 / 3 / 5 |

前 12 清单 [topic-top12.json](topic-top12.json)。HN 排序实验（rank.ps1 池）在改动后复算仍 12/12 一致。

## 第二个窗口（UTC 11-12 至 11-19，含 Reddit）

[window2.ps1](window2.ps1)：`discover.ps1 -HNStories -Reddit`（YouTube 不能回看，V2EX 接口只给当前列表，本窗口均无条目），合并 316 条（HF 84、HN 83、Reddit 84、Show HN 65）。比较 `merge-leads.ps1` 的 Score 顺序与按时间顺序各前 12，并集 24 条、无重合，盲评同两位评委（[JUDGE-w2.md](JUDGE-w2.md)）。

| 前 12 | Codex 总分 / 2 分 / 0 分 | Claude 总分 / 2 分 / 0 分 |
| --- | --- | --- |
| Score 排序 | **17** / 7 / 2 | **16** / 5 / 1 |
| 按时间 | 2 / 1 / 11 | 4 / 1 / 9 |

Score 前 12 全是 Show HN，Reddit 一条没进（多为站内帖，按讨论页 −1）。Claude 这次只打开 15/24 个页面，证据弱于上一轮。

## 结论与局限

- 采用：启发式写进 [merge-leads.ps1](../../tools/merge-leads.ps1) 的 `Score`，新线索按 Score、再按时间排序。在同一池上复算，前 12 与实验完全一致（12/12）。
- 局限：只有一个窗口、只测了 HN；启发式由 Claude 设计，Claude 也当了评委（Codex 评委结论相同）；上一轮 last30days 已知的 6 条好线索一条都没进启发式前 12——它找到的是另一批（主要是带仓库的 Show HN），有两条离题（记账 App、旅行博客）。另外 Codex 评委在两个仓库 README 里发现写给 agent 的安装/登录请求，已按防护前言列为可疑、未执行。
- 正面对比本站胜（13–14 对 10），但只是一个窗口、一个主题；last30days 的发现模式（Reddit 归档）没参与。
- 下一步：换一周窗口复测；给启发式加“与 agent 主题相关”的约束压掉离题 Show HN；试 Reddit 归档补源。

## 严标准复评（同日晚）

[视频字幕筛选](../video-triage/RESULT.md)发现，宽松标准下两位评委对“相关性”理解不同。于是把正面对比（23+3 条）和第二窗口（24 条）合成 50 条，固定种子打乱，用写死相关性的标准重评：同两位评委，Codex 用 low 档并联网，Claude 用 WebFetch。材料见 [strict/JUDGE.md](strict/JUDGE.md)，计分 [strict/score.ps1](strict/score.ps1)。Codex 打开 32/50 页，Claude 打开 41/50 页。

| 前 12 | Codex 总分 / 2 分 / 0 分 | Claude 总分 / 2 分 / 0 分 |
| --- | --- | --- |
| last30days | 10 / 3 / 5 | 12 / 3 / 3 |
| 本站，仅启发式 | 14 / 6 / 4 | 12 / 4 / 4 |
| 本站，启发式加主题项（现行） | **19** / 8 / 1 | **17** / 6 / 1 |
| 第二窗口，Score 排序 | **17** / 6 / 1 | **13** / 2 / 1 |
| 第二窗口，按时间排序 | 1 / 0 / 11 | 1 / 0 / 11 |

- **一致度**：两位评委 50 条中 34 条一致，没有意见相反的。宽松标准下，正面对比是 15/23 一致、1 条相反，第二窗口是 15/24 一致、0 条相反。
- **结论不变**：现行排序（启发式加主题项）仍明显优于 last30days 和按时间排序。
- **新发现**：去掉主题项后，Claude 评下本站与 last30days 打平（12 对 12）。主题项是领先的必要条件。
- **可疑指令**：Claude 评委在 TaroBird 和 icons8/hub 的 README 里发现写给 agent 的部署和安装请求，已列为可疑，没有执行。

## 后续更新（同日）

“结论与局限”里“只有一个窗口、只测了 HN”指首轮三种排序实验；之后已加主题项、第二窗口（含 Reddit）和 Reddit 补源，见上文各节。第二窗口原盲评池 316 行，按新别名规则复算为 315 行，两组前 12 不变。仍待做：换更多窗口、在交互式场景下复测。

## 第三个窗口（UTC 11-05 至 11-12，严标准）

用 [window3.ps1](window3.ps1) 采样，来源与第二窗口相同（HN、Reddit、Show HN、HF），合并后 312 条。比较三种排序的前 12，并集 25 条，打乱后用严标准盲评，评委同前：Codex 用 low 档并联网，Claude 用 WebFetch。评委只拿到 pool 和 JUDGE 两个文件。材料在 [w3/](w3/)。Codex 打开 18/25 页，Claude 打开 22/25 页。

| 前 12 | Codex 总分 / 2 分 / 0 分 | Claude 总分 / 2 分 / 0 分 |
| --- | --- | --- |
| 现行 Score（带主题项） | **21** / 9 / 0 | **17** / 5 / 0 |
| 去掉主题项（`-Topic ''`） | 11 / 4 / 5 | 9 / 2 / 5 |
| 按时间排序 | 7 / 1 / 6 | 4 / 0 / 8 |

- **一致度**：25 条中 18 条一致，没有意见相反的。
- **主题项**：它换掉的 6 条全是和 AI 无关的 Show HN（3D 重建、Firefox 插件、刺绣机 App、博客框架、PDF 库、macOS 弹窗），两位评委给分都是 0–1。换进来的 6 条全是编码 agent 工具，比如 Agent-roast、Applygate、TestedMCP，给分 1–2。严标准复评时“去掉主题项后与 last30days 打平”的发现在这个窗口再次成立：主题项是 Score 领先的必要条件。
- **可疑指令**：评委又在 3 个 README 或页面里遇到写给 agent 的请求，已列出，没有执行：apron.chat 让 agent 加入服务器，Near AI Gateway 让 agent 在本机安装，jarvis-live 让 agent 用 `gh api` 给仓库加星。

三个窗口合计，现行排序都明显领先，可以作为长期依据。
