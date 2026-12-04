# 宽采后置去重、分层预筛与语义粗分加固实验（2026-12-04）

## 背景与问题定位

2026-12-04 09:57（悉尼）首次在无人值守心跳中以新宽采 + `triage-leads.ps1` 产出线上 `runs/2026-12-04/triaged.json`，当即暴露出 5 处可量化退化（预注册方案见 [PROTOCOL.md](PROTOCOL.md)）：

1. **大块粗分掉块与长尾超时**：默认 `ChunkSize=80` / `agy` 22 KB 提示上限导致每批塞入 60–66 条，`Chunk 3` + `Chunk 4` 约 123 条（**30.75%**）两轮原块重试均失败，`validCount` 仅 `277/400`，粗分耗时达 **15 分 25 秒**。
2. **`rule-fallback` 涨分反超 LLM**：`New-RuleRow` 将 `RuleScore=4` 映射到 `TriageScore=4`（Tier 1）且不区分回退来源，未做语义评审的回退条抢占 Top 12 中的 **4 席（33.3%）**。
3. **空预发布与同仓刷屏**：`openai/codex` 3 天发出 10 个 release，其中 9 个为无发布说明的空壳 alpha（`Release 0.175.0-alpha.21..28`、`0.176.0-alpha.1`），且 Top 12 无同仓上限，两条空 alpha 占据 `official` 2/4 席位，挤出带实质变更日志的 Antigravity CLI `1.5.22` 与 Claude Code `v2.1.336`。
4. **正文项目链接未提取导致跨帖重复与 Reddit 盲区**：16 条 `Project=$null` 的 Reddit/V2EX 线索在 `Snippet` 中明写 GitHub/HuggingFace 原作地址，`erkamyaman/rust-anything` 在 Reddit 被跨帖 4 次却保持 4 条独立线索，且 Reddit 直连受阻时日报 agent 缺少原作链接入口。
5. **`MaxItems=400` 按 `RuleScore` 硬截断复活关键词偏见**：当日 526 条未见线索按 `RuleScore` 截前 400 直接丢弃 126 条，误杀 **30/44 条 V2EX（68%）**、**11/40 条 Feeds（27.5%）** 及 `Amazon Ergo [1154]`、`Ergo on Modelplane`、`Grok Build (previously Cursor)`、`MiniCPM5-15B` 本地基准、`Strata 8GB` 等非预设关键词线索。

## 改动摘要（均保持纯 ASCII，兼容 Windows PowerShell 5.1 与 7）

- [`tools/merge-leads.ps1`](../../tools/merge-leads.ps1)：
  - `Extract-SnippetProject`：当 `Project` 为空时从 `Snippet` 提取未截断的 GitHub / arXiv / HuggingFace（含 `datasets/`、`spaces/` 三段路径，屏蔽保留路由与 `...`/`…` 截断残链）补填 `Project`；仅在提取键未入账时纳入去重键，防止讨论帖提及已知大仓库时被标为 `Known=true` 沉底。
  - `Get-DiscussionTitleKey` + `$byTitle`：对无外链讨论帖按归一化标题合并跨版跨帖重复（保留最长摘要，合并分组时同步重映射全部旧标题键），主 `Key` 仍保持标准讨论键。
  - `Test-BarePrerelease`：识别 `alpha`/`beta`/`rc`/`nightly`/`canary`/`dev`/`pre`/`preview` 且发布说明为空/模板/`<45` 字符的空壳预发布，记 `IsBarePrerelease=$true` 并扣 5 分（保留带实质说明的预发布）。
- [`tools/triage-leads.ps1`](../../tools/triage-leads.ps1)：
  - `Select-StratifiedPool`：入池前剔除空壳预发布、`skills.sh`-only 限 5 条、同仓 `gh-rel:` 限最新 2 条；超 `MaxItems` 时按主来源 Round-Robin 分层抽样（源内优先跨源、已知工具更新、高互动与规则分），消除 `RuleScore` 关键词截断偏见。
  - `New-RuleRow` + `Sort-TriageRows`：回退条标 `is_fallback=$true` 且封顶 `score <= 3`（永不进入 Tier 1 抢占 LLM 4–5 分席位），同分时 LLM 评审条排在回退条之前；同时对规则回退模式保留高互动救援。
  - `Select-ScoreTieredRoundRobin`：增加同仓单席上限（同一 `gh:<owner>/<repo>` / `gh-rel:<owner>/<repo>@*` 家族在 Top N 的 Tier 1/2 中最多占 1 席）。
  - 分块与自愈：默认 `$ChunkSize` 由 `80` 降至 `35`（`agy` 单批上限由 22 KB 降至 12 KB）；失败块（`>10` 条）改用深度优先栈自适应二分重试，配合连续失败熔断（连续 4 次失败且 0 成功即提前退回规则，防全局宕机长期锁死心跳）与总时长上限；小块最终失败时保留当次已校验的合法 LLM 评分；在 `triaged.json` 补齐诊断字段（`poolBeforeCap`、`droppedBarePrereleases`、`callsMade`、`chunksTotal`、`chunksBisected`、`chunksFailed`、`fallbackCount`、`IsFallback`）。
- [`tools/test-discover.ps1`](../../tools/test-discover.ps1)：新增 3 项回归测试（共 28 项），覆盖摘要项目链接提取/截断拒收/HF 三段路径/已知仓库防沉底、空预发布识别、分层预筛、回退封顶、同仓单席与模拟 CLI 自适应二分。

## 前后量化对照

### 1. 生产数据卫生与 400 条入池召回（`runs/2026-12-04` 真实 12 源分片，同一份日报前 `ledger.jsonl`）

| 指标 | **Before（旧版）** | **After（新版）** | 变化 |
| --- | ---: | ---: | ---: |
| 未见线索总数（去重后） | 526 | 520 | −6（跨帖合并） |
| 摘要含 GitHub/HF 链接但 `Project=$null` 条数 | **16** | **0** | **−100%** |
| `erkamyaman/rust-anything` 重复条数 | **4** | **1** | **−75%** |
| 400 条粗分池中的空壳预发布数 | **9** | **0** | **−100%** |
| 400 条粗分池中的 `skills.sh`-only 数 | 14 | 5 | −64% |
| **V2EX 入池覆盖率** | **14 / 44 (32%)** | **44 / 44 (100%)** | **+68 pp** |
| **HN Broad 入池覆盖率** | **25 / 60 (42%)** | **60 / 60 (100%)** | **+58 pp** |
| **Lobsters / HN 入池覆盖率** | 67% / 86% | **100% / 100%** | +33 / +14 pp |
| **预注册 6 组非关键词高信号线索入池召回** | **1 / 6 (16.7%)** | **6 / 6 (100.0%)** | **+5 条（全部挽回）** |

> 挽回的 5 组原被截断丢弃的高信号线索：`Introducing Amazon Ergo [r/LocalLLaMA 1154]`、`Ergo (Day 0) on Modelplane [HN Broad]`、`[Simon Willison] Grok Build (previously Cursor)`、`MiniCPM5-15B Personal Benchmark`、`Strata on 8 GB GPUs`。

### 2. 故障自愈与可控消融（同一份 400 条 2026-12-04 数据）

**2A. 模拟 CLI 故障下的分块覆盖率与调用开销**（脚本：[run_bench2a.ps1](run_bench2a.ps1)）：

| 故障场景 | **Before（80 条/块，原块重试）** | **After（35 条/块 + DFS 自适应二分 + 熔断）** | 提升 |
| --- | --- | --- | --- |
| `size45`（>45 条超时） | `31/400` (**7.8%**), 13 calls, 12/12 回退 | **`400/400` (100.0%)**, 14 calls, **0/12 回退** | **+92.2 pp** |
| `size25`（>25 条超时） | `0/400` (**0.0%**), 14 calls, 12/12 回退 | **`400/400` (100.0%)**, 38 calls (12 次二分), **0/12 回退** | **+100.0 pp** |
| `poison`（2 条毒丸致截断 JSON） | `276/400` (**69.0%**), 9 calls, 9/12 回退 | **`384/400` (96.0%)**, 24 calls (4 次二分), 仅隔离 16 条 | **+27.0 pp** |
| `dead`（CLI 全局宕机） | `0/400`, 盲目重试 **14 次**（最坏 ~28 分钟） | `0/400`, 连续 4 败触发熔断（仅 **4 次**调用即退回） | **−71% 无效等待** |

**2B. 固定同一份 400 条 LLM 评分 + 精确复现 30.75%（123 条）掉块掩码的可控消融**：

| 指标 | **Before** | **After** |
| --- | ---: | ---: |
| Top 12 中被 `rule-fallback` 抢占席位 | **2 / 12** | **0 / 12** |
| Top 12 中的空壳 alpha 席位 | **1** | **0** |
| Top 12 中的同仓重复席位 | **1** | **0** |
| Top 12 中经 LLM 核验的 Tier 1（>=4 分）席位 | 10 / 12 | **12 / 12** |

### 3. 历史 3 天预注册金集回归（`experiments/open-discovery/exp1`，14 条金集）

| 模式 | **Before** | **After** | 结论 |
| --- | ---: | ---: | --- |
| `-RuleFallback` | 4 / 14 (28.6%) | 4 / 14 (28.6%) | 零退化 |
| 既有 `b2-raw` LLM 评分全量回放 | 9 / 14 (64.3%) | **10 / 14 (71.4%)** | **+1 条命中**（2026-12-03 3/7 -> 4/7） |
| 30% 掉块压力测试（`fbInTop` 抢位数） | 3 席被回退抢占 | **0 席被回退抢占** | 彻底消除回退抢位 |

### 4. 端到端独立盲评（`runs/2026-12-04` Top 12：今日生产旧版 vs 改进新版）

将今日线上旧版 Top 12（[before-triaged.json](before-triaged.json)）与改进新版 Top 12（[after-triaged.json](after-triaged.json)，12 批 × ≤35 条均 `400/400 = 100%` 完整解析）合并去重得 21 条（重合 3 条），固定种子打乱并隐藏分组与分数（[blind-pool.json](blind-pool.json)），交由无历史独立评委按 `experiments/open-discovery/exp2/JUDGE-blind.md` 0/1/2 严标准逐条联网核实打分（21/21 条 `verified: true`，见 [blind-scores.json](blind-scores.json) 与解盲键 [blind-key-PRIVATE.json](blind-key-PRIVATE.json)）：

| 盲评指标 | **Before（今日线上旧版）** | **After（改进新版）** | 差值 |
| --- | ---: | ---: | ---: |
| **盲评总分（满分 24）** | **17 / 24** | **21 / 24** | **+4 (+23.5%)** |
| **2 分高价值条数** | **7 / 12** | **9 / 12** | **+2** |
| 1 分条数 | 3 / 12 | 3 / 12 | 0 |
| **0 分噪音条数** | **2 / 12** | **0 / 12** | **−2（清零）** |
| **2 分官方实质更新（`official`）** | **1 / 4**（2 条空 Codex alpha 得 0 分） | **4 / 4**（全部 4 席满 2 分） | **+3 席** |
| 自动提取的跨源实体数 | 7 | **12**（新增 `google antigravity`、`llama.cpp`、`codex cli`、`anthropic` 等） | +5 |

新版独有命中的关键 2 分条目包括：`Antigravity CLI 1.5.22`（新增非交互查额度子命令 `agy usage`）、`OpenAI Codex rust-v0.174.0`（稳定版，取代 2 条 0 分空 alpha）、`Amazon Ergo-1.0`（1.1T/55B MoE 开源推理模型）、`Web-Bench 多 agent 编排实测`、两篇多 agent 架构/交接事故深度复盘。

## 独立代码审查与验证

- **独立代码审查**：无历史独立审查员通审改动后报告 0 项高严重度、5 项中严重度（摘要中段 `...`/`…` 截断 URL 拦截顺序、HF `datasets`/`spaces` 三段路径与保留路由屏蔽、全局宕机熔断与总耗时预算、`$byTitle` 合并旧组指针同步、小块最终失败保留已校验 LLM 评分），**5 项中严重度及主要低严重度项均已当场修复并补入回归测试**。
- **全仓测试**：macOS PowerShell 7.7.0 下全仓 11 套测试（`test-discover` 28/28 含 ASCII 检查、`test-heartbeat` 43/43、`test-knowledge` 30/30、`test-feedback` 7/7、`test-dispatch` 12/12、`test-report-dates` 20/20、`test-start` 7/7、`test-notify` 6/6、`test-platform`、`test-watch-releases`、`test-check-docs`）与 `check-docs.ps1` **100% 通过**。

## 局限与说明

- **方法学透明说明**：端到端对照中，Before 使用的是今日 09:57 线上 `agy`（`gemini-4-neon-low`，64 条大块，2 块失败 `277/400`）的真实输出；After 在当前沙箱离线环境下，由无历史 `flash` 轻量级子 agent 按完全相同的 `$triagePreamble` 与 35 条分块产出 `400/400` 评分；因此另做了**固定同一份 LLM 评分 + 30.75% 掉块掩码的可控消融（2B）**与**历史 3 天原评分回放（3）**，独立证明规则/预筛/定序/二分四项改动本身即成立。
- **跨平台复测**：Windows PowerShell 5.1 / 7 实机复跑待随 `NEXT.md` 第 12 条一并完成（纯 ASCII 检查与 5.1 语法审查已通过）。

**撤回方式**：`git revert` 本次提交即可完整回退。
