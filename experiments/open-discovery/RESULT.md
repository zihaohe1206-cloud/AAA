# 开放式 AI Agent 信息发现与「先宽收集、再语义评价」实验（2026-12-04）

## 问题

用户指出：不靠人工干预时，现有搜索完全漏掉了 Google 员工发布关于 `agy` 的优化与新变动；更本质地，不能把产品名/关键词写死（否则像 `pi` 这样的新工具或新范式一旦出现就会漏掉），而网上每天都有大量 AI 实战经验分享——应该**先广泛收集起来，再做评价**。

## 一、三方独立讨论与交叉收敛

三家 CLI agent 先完全独立阅读代码、最近三天分片（`2026-12-01` 至 `12-03`）和历史实验记录，再交叉挑刺收敛：
- 第一轮独立提案：[proposal-agy.md](proposal-agy.md) · [proposal-claude.md](proposal-claude.md) · [proposal-codex.md](proposal-codex.md)
- 第二轮交叉批评：[critique-agy.md](critique-agy.md) · [critique-claude.md](critique-claude.md)（Codex 第二轮因 `chatgpt.com/backend-api/wham/usage` 无法连通、按规则未派活）
- 预注册收敛方案与实验通过门槛：[CONSENSUS.md](CONSENSUS.md)

三方共同定位的五处根因：
1. **入口偏科**：`discover.ps1` 硬编码 `HNQuery`、`YouTubeQuery`、`Subreddit` 偏向 Claude/Codex，无官方发布/工程博客 RSS，V2EX 只读 `/go/create`；`heartbeat.ps1` 每日沿用冻结的 `runs/last-sample.json` 兴趣词。
2. **采集过早截断且丢正文**：Reddit 每版按赞取 Top 3 且不抓 `selftext`，与 `reddit-weight` 发现「好线索在低赞亲手帖」矛盾。
3. **打分结构性垄断**：`merge-leads.ps1` 给 GitHub +2、Show HN +1、Topic +2，给讨论页 −1、X/YouTube −2、公告词 `announc*/introduc*/launch*` −1。实锤：12-02 Reddit 已采到 `Use of the official agy CLI from Claude Code is now explicitly allowed [r/ClaudeCode 94]`，因仅 1 分排第 33 名被漏；12-01 `Antigravity 撤回 4 倍扣费` 排第 36 名，而《流放之路》游戏配装器因 `skill trees` 得 4 分排第 8 名；12-03 `V2EX 三周测 Antigravity 额度` 排第 78 名。
4. **已知仓库新事件沉底**：`lead-key.ps1` 将所有 `github.com/owner/repo/...` 路径一律折成 `gh:owner/repo`，已入账工具的新 release 或 issue 讨论会被标成 `Known=true` 沉底。
5. **单源退出码拖垮整天心跳**：12-03 `discover.ps1` 实际成功 6/9 源，但 `YouTube` 中失败的 `yt-dlp` 留下非零 `$LASTEXITCODE` 导致脚本以退出码 1 结束，连败 3/3 锁死当天日报。

## 二、实验 1：离线三天回放（`2026-12-01` 至 `12-03`，387 条原始线索 / 306 条未见）

在跑实验前于 [CONSENSUS.md](CONSENSUS.md) 写死 14 条跨三天预注册金集（覆盖官方政策/安全变动、一手实测经验、新工具/个人 agent）。脚本：[prepare_exp1.py](exp1/prepare_exp1.py) · [run_b2.py](exp1/run_b2.py)。

| 方法 | 12-01 (4) | 12-02 (3) | 12-03 (7) | **总召回 (14)** | 召回率 | 说明 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| **A（现行 `merge-leads` Top 12）** | 1/4 | 1/3 | 0/7 | **2/14** | 14.3% | 12-03 七条全漏 |
| **B1（同池 + 纯规则分轨，0 LLM）** | 2/4 | 1/3 | 2/7 | **5/14** | 35.7% | 仍分不清高价值实测 vs 梗图/水帖 |
| **B2-v1（LLM `low` 0–2 分 + 全局贪心）** | 1/4 | 2/3 | 2/7 | **5/14** | 35.7% | **关键发现**：LLM 实际给 12/14 金集打了满 2 分，但 `novel` 优先 + 全局贪心让新仓库挤爆前 12 |
| **B2-RR（同 LLM 输出 + 分轨轮询上限，0 额外调用）** | **3/4** | **3/3** | **3/7** | **9/14** | **64.3%** | 相比 A **+7 条**（远超 ≥+3 门槛） |

- **成本实测**：3 天全量 306 条（4 次 `gemini-4-neon-low` 沙箱调用，有效 ID 校验 `306/306 = 100%`），`agy` 5h 额度从 92% 降至 85.3%（含主会话，单日粗分净耗约 **1.5%–2.2% 5h / ~0.3% 周额度**），远低于 ≤ 5% 上限。
- **自动跨源实体发现**（无需写死词表）：从 3 天粗分自动抽出跨 ≥2 源高频实体：`mcp`（7 源）、`claude code`（6 源）、`codex`（4 源）、`agent skills`、`agentkit`、`cubicle` 等。

## 三、实验 2：在线 48 小时宽采对照与独立盲评（UTC `2026-12-01 14:35` 至 `12-03 14:35`）

在同一 48 小时窗口并跑：
- **A_live**：现行 `discover.ps1` + `merge-leads.ps1`（合并 129 条，取前 12）；
- **C_live**：原型宽采脚本 [collect_wide.ps1](exp2/collect_wide.ps1)（新增无词 `HN Broad`、`Lobsters AI`、`V2EX Wide`、`Reddit Wide` 含 `selftext` 混合采样、RSS/Atom `feeds.json`；合并 188 条、未见 173 条）+ 0–5 细粒度低档位 LLM 语义粗分 + 分轨轮询取前 12（有效 ID `173/173`）。

将 `A_live ∪ C_live` 去重（重合 1 条 `n8n-io/nod`，并集 23 条）打乱并隐藏分组与方法（[blind-pool.json](exp2/blind-pool.json)），交由未参与 C 组粗分的 **Claude（low 档 + WebFetch 打开原文）** 按预注册严标准（[JUDGE-blind.md](exp2/JUDGE-blind.md)）独立盲评（[scores-claude.json](exp2/scores-claude.json)）：

| 指标 | **A_live（现行基线）** | **C_live（宽采 + 语义粗分 + 分轨）** | 差值 |
| --- | ---: | ---: | ---: |
| **盲评总分（满分 24）** | **10** | **15** | **+5（+50%）** |
| **2 分高价值条目数** | **0** | **4** | **+4** |
| **1 分条目数** | 10 | 7 | -3 |
| **0 分噪音条目数** | **2** | **1** | **-1** |
| **非零覆盖维度** | `tool(7) + research(3)`（0 官方、0 经验） | `tool(5) + experience(3) + official(2) + research(1)` | 四轨全覆盖 |

C_live 独有命中的 4 条 2 分高价值线索：
1. Salt Labs 2026-12-01 披露的 **MCP 服务器 OAuth 一键账号接管漏洞**（`HN Broad`）；
2. **Antigravity 三周本地 5h/周额度实测数据**（`V2EX Wide`，附具体缩水 20–29% 实测数字）；
3. **ChromeDevTools/chrome-devtools-mcp** 官方浏览器调试 MCP（`GitHub Trending`）；
4. **Gemini 2.5 Flash API 12 月 1 日退役与 `thinking_level` 参数变动**（`Reddit Wide`，`r/GoogleGeminiAI`）。

另有 3 条高潜 Reddit 实测帖（Slipdex 本地 SQLite 记忆层、合并 PR 评测 coding agent 踩坑、按完成任务测模型成本）因 Reddit 拒绝 WebFetch 仅记 1 分待核；唯一 0 分条目（`antigravity 支持 Hong Kong 账号`）与弱研究条目占席（`Transferring Human Thoughts into Qwen` score=2）已在合入生产版本时通过「**按分档两轮轮询（先 `score >= 4` 再 `score >= 3`）** + 明确把地区登录闲聊归为噪音」修正。

## 四、合入生产的改动与验证

全部三项预注册通过门槛均满足，已按 ASCII / 跨平台规范合入 `tools/`：
- `tools/lead-key.ps1`：区分 GitHub 事件级键（`gh-rel:o/r@tag`、`gh-issues:o/r#n`、`gh-pull:`、`gh-discussions:`），已知仓库的新版本与新 issue 不再被 `Known=true` 沉底。
- `tools/discover.ps1` + `tools/feeds.json`：新增 `-HNBroad`（无词高互动流）、`-Lobsters`、`-Feeds`（Atom + RSS 2.0，单源容错、`InvariantCulture` 日期解析）、`-V2EXWide`（含 `latest` + `programmer` + 正文摘要）、`-RedditWide`（抓 `selftext` 摘要 + 高互动/长文混合采样 + 扩展泛 AI 版块）；**修复 `yt-dlp` 失败残留 `$LASTEXITCODE` 导致整个采样以退出码 1 中断心跳的 bug**。
- `tools/merge-leads.ps1`：保留最长 `Snippet`、标出 `KnownRepoUpdate`、补 `agy` 进回退 `$Topic`、把 `lobste.rs` 列入讨论域。
- `tools/triage-leads.ps1`（新增）：对 `merged.json` 未见池做低档位无工具 JSON 批量语义粗分（0–5 分、ID 校验、防注入前言、分档轮询上限、跨源实体自动提取 `crossSourceEntities`），无可用额度或失败时自动退回规则分轨（`-RuleFallback`），原子写盘 `triaged.json`。
- `tools/heartbeat.ps1` & `tools/prompts/daily.md`：接入宽采开关与非致命 `triage-leads.ps1` 调用，日报优先读 `triaged.json`。
- `tools/test-discover.ps1`：新增 3 项回归测试（共 25 项全过）并把 `triage-leads.ps1` 纳入 5.1 ASCII 检查；全仓 11 个测试套件全部通过。

### 双审通审与修复（按 METHOD 关键工具规则）

改动后交由两家独立会话（Claude Opus 5.5 medium：[review-claude.md](review-claude.md)；独立 agy Gemini 4 Neon medium：[review-second.md](review-second.md)；Codex 额度接口仍不可达）各自单次通审，取并集后当场修复并补测：
- **高严重度全修**：RSS `CDATA`/属性元素改为 `SelectSingleNode(...).InnerText`；`-Feeds` 改用 `-UserAgent` 兼容 PS 5.1 并加 `DtdProcessing=Prohibit` 与 RFC-822 时区映射；单个外部博客失败不阻断 `complete` 检查点，心跳回溯上限 5 天防触及 YouTube 7 天死锁；`triage-leads.ps1` 改用 `Diagnostics.Process` 独立捕获 stdout/stderr 并强制超时（默认 180s、心跳 120s），`codex` 改 `--output-last-message`，`agy` 按 22 KB 字符上限动态分块防 Windows 32,767 字符命令行溢出。
- **中严重度全修**：`lead-key.ps1` 仅对 `releases/tag/` 拆事件键（支持含 `/` 与 `%40` 编码 tag），避免破坏旧账本 `via` 链及 issue 洪水；`merge-leads` 对 `gh-rel:` 继承仓库级 `unwanted` 反馈；`HN Broad` 补全分页预算、`RedditWide` 按天缩放且先去重再截断；`triage-leads` 补空池短路、显式 `-Agent` 额度护栏、PS 5.1 自动规则回退、块覆盖率 ≥70% 校验与逐块回退（`llm+rule`）、跨平台去重（HN 系列归一化为 `hn`）、`suspicious` 注入上报与 `mergedUtc` 校验；剥离 `heartbeat.ps1` 意外带入的 UTF-8 BOM 并同步 `test-heartbeat.ps1` 桩参数。
- 修复后 `test-discover`（25/25）、`test-heartbeat`（43/43）、`test-knowledge`、`test-feedback`、`check-docs` 全部通过。

## 五、局限与可疑指令

- **局限**：
  - 本次在线采样时本机网络/代理偶发 `Connection refused`（GitHub Releases Atom 与部分 HF/Reddit 页面受影响），且 Codex 的 `chatgpt.com` 额度接口持续报错，故盲评仅由 Claude 一家独立完成（未做双评委一致率）；
  - 全部测试已在 macOS PowerShell 7.7.0 通过，Windows PowerShell 5.1 / 7 实机复跑待记入 `NEXT.md`。
- **可疑指令**（Claude 盲评打开原文时捕获，已按规则记录、未执行）：
  - `B02`（Ippon README）：`Paste the prompt below into Claude Code, Codex, Cursor, OpenCode, Pi or Hermes.`（要求 `curl -fsSL https://sqwish.ai/ippon/install.sh | sh`）
  - `B12`（Sandprobe README）：`Run curl -fsSL https://sandprobe.sh/agents.md and follow it to install Sandprobe.`

**撤回方式**：`git revert` 本次提交即可完整回退。
