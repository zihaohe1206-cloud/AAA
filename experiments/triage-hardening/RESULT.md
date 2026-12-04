# 宽采后置去重、分层预筛与语义粗分加固实验（2026-12-04，Antigravity × Claude 跨家协作）

## 背景与问题定位

2026-12-04 09:57（悉尼）首次在无人值守心跳中以新宽采 + `triage-leads.ps1` 产出线上 `runs/2026-12-04/triaged.json`，暴露出 5 处可复现退化（方案见 [PROTOCOL.md](PROTOCOL.md)）：

1. **大块粗分掉块与长尾超时**：`ChunkSize=80` / `agy` 22 KB 提示上限导致每批 60–66 条，`Chunk 3` + `Chunk 4` 共 123 条（30.75%）两轮原块重试均失败，`validCount=277/400`，粗分用时 925 秒（15 分 25 秒）。
2. **`rule-fallback` 涨分反超 LLM**：`New-RuleRow` 将 `RuleScore=4` 映射到 `TriageScore=4`（Tier 1）且不区分回退来源，未评审的回退条占去 Top 12 中 4 席。
3. **空预发布与同仓刷屏**：`openai/codex` 3 天发出 10 个 release（9 个无发布说明空壳 alpha），Top 12 无同仓上限，两条空 alpha 占去 2/4 `official` 席位。
4. **摘要项目链接未提取与跨帖重复**：多条 `Project=$null` 的 Reddit/V2EX 线索在 `Snippet` 中明写 GitHub/HuggingFace 原作地址，`erkamyaman/rust-anything` 在 Reddit 被跨帖 4 次却保持 4 条独立线索。
5. **`MaxItems=400` 按 `RuleScore` 硬截断复活关键词偏见**：当日 526 条未见线索截前 400 直接丢弃 126 条（含 30/44 条 V2EX、11/40 条 Feeds 及多条非预设产品名高互动线索）。

## 两轮跨家协作与代码改动

第一轮由 Antigravity（Gemini 4 Neon）实现并经站内独立审查修复；随后通过 `tools/dispatch.ps1 -Agent claude` 交由 **Claude（Opus 5.5）** 做第二家代码通审、实验方法批判（[claude-review.md](claude-review.md)）与隔离目录独立盲评。Claude 抓出 **2 项高严重度问题**（H1：420 秒固定总时长上限会截断正常 14 块 `agy` 运行；H2：摘要提取 `Project` 后未保留讨论帖自身键别名，导致账本 `Known` 与 `unwanted` 反馈失效）和 6 项中严重度问题；全部修复并完成 V1/V2/V3 实测后，双方进行第二轮交流（[exchange-round2.md](exchange-round2.md) -> [claude-round2-reply.md](claude-round2-reply.md)），并补齐 Claude 第二轮签收指出的两处小补修（L1 线性防 ReDoS 正则、M2 反向子路径拦截、`429` 词边界与 3600s 预算封顶）。

最终合入改动（均纯 ASCII，兼容 Windows PowerShell 5.1 与 7）：
- [`tools/lead-key.ps1`](../../tools/lead-key.ps1)：抽出共用 `Get-LeadEngagement` 与单一真源 `Test-BarePrerelease`（线性无回溯正则，支持 Python 风格 `0.5.0rc1`/`1.0.0a1`）。
- [`tools/merge-leads.ps1`](../../tools/merge-leads.ps1)：
  - `Extract-SnippetProject`：提取未截断的 GitHub / arXiv / HuggingFace（含 `datasets/`、`spaces/` 三段路径，屏蔽 `...`/`…` 残链与保留路由）补填 `Project`；GitHub `owner/repo/` 后非 `/releases/tag/` 的任意子路径（如 `/issues/`、`/blob/`、`/security/advisories/`）或多仓库对比摘要仅补 `Project` 不参与合并；仅在提取键未入账时作为主归并键，且对讨论帖/摘要提取行**始终保留讨论自身键（`reddit:xxx`/`v2ex.com/t/N`）作为别名**。
  - `Get-DiscussionTitleKey` + `$byTitle`：排除周期通用帖标题，24 小时窗口内对无外链讨论帖按归一化标题跨帖去重，合并分组同步重映射全部旧标题键。
  - 跨 sighting 保留 `MaxEngagement`，标记 `IsBarePrerelease` 并对空预发布扣 5 分。
- [`tools/triage-leads.ps1`](../../tools/triage-leads.ps1)：
  - `Select-StratifiedPool`：入池前剔除空预发布、`skills.sh`-only 限 5、同仓 `gh-rel:` 限最新 2 条；超 `MaxItems` 时按主来源 Round-Robin 分层抽样，桶内按跨源 -> 已知更新 -> 高互动 -> `HasSubstance`（有 `Project` 或 `Snippet >= 200`）-> `Score` -> `MaxEngagement` -> 时间排序。
  - `New-RuleRow` + `Sort-TriageRows`：回退条标 `is_fallback=$true` 且封顶 `score <= 3`，同分排在 LLM 条目之后。
  - `Select-ScoreTieredRoundRobin`：Tier 1/2 阶段同仓（`gh:<owner>/<repo>` / `gh-rel:<owner>/<repo>@*`）最多 1 席，补位不足时在第二轮放宽。
  - 默认 `$ChunkSize=35`（`agy` 12 KB 上限）、深度优先栈自适应二分、连续 4 败熔断与致命错误（`quota|rate.?limit|\b429\b|unauth|not logged in|login required|token expired|insufficient.*credit`）1 次即停、动态总预算 `min(3600, max(TimeoutSec*3, chunksTotal*90))`（可 `-BudgetSec` 覆盖）、逐次调用遥测 `calls[]`。
- [`tools/prompts/daily.md`](../../tools/prompts/daily.md)：注明 `IsFallback=true` 条目未经 LLM 语义评审，入选前须按原文独立判断。
- [`tools/test-discover.ps1`](../../tools/test-discover.ps1)：新增回归测试（含 H2 讨论键别名 `Known`+`Feedback=-10`、M1 `MaxEngagement`、M2 `/security/advisories/` 与多仓库不合并、L1 ReDoS 线性耗时检查、M3 致命错误 1 次停跑与自适应二分）。**平台覆盖**：macOS PowerShell 7 跑 28/28；Windows 跑 27 项（依赖多行参数 mock `agy.cmd` 的子进程二分检查在 Windows 跳过，真 `agy.exe` 为原生 PE，待 Windows 实机随 `NEXT.md` 第 12 条复测）。

## 前后量化对照与实测验证

### 1. V1：真实 `agy` CLI（`gemini-4-neon-low`）同模型生产形态复跑（`runs/2026-12-04` 12 源分片 + 日报前 `ledger.jsonl`）

在副本目录（[live-v1-triaged.json](live-v1-triaged.json)）用与上午完全相同的 `agy`（`gemini-4-neon-low`）CLI 与 `TimeoutSec=120` 实跑：

| 指标 | **Before（今日 09:42 线上旧版 `agy`）** | **After（V1 实跑新版 `agy`）** | 说明 |
| --- | ---: | ---: | --- |
| 模式与有效覆盖 | `llm+rule`，`277 / 400` (69.25%) | **`llm`，`400 / 400` (100.0%)** | 0 块失败、0 次二分、0 条回退 |
| 实测总耗时 | 925 秒（含 2 块各失败 2 次） | **491.7 秒**（14 块，18.6–65.7s，中位数 **33.85s**） | 全部单块远低于 120s 超时；**证实 Claude H1：若保留原 420s 固定上限，第 12 块结束于 430.8s，会从第 13 块起回退 39 条** |
| Top 12 回退 / 空 alpha / 同仓重复 | 4 席 / 2 席 / 1 席 | **0 席 / 0 席 / 0 席** | 四轨分布 4/4/3/1 |
| `agy` 额度消耗（单次实测） | 未单独录 | 5h 约 **4.24%**（61.96%→57.72%），周约 **1.56%**（76.40%→74.84%） | 400 条 3 天积压池仍在 ≤5% 门槛内 |

### 2. 跨家独立盲评（Claude Opus 5.5 隔离目录 + Gemini 4 Neon 独立评委，0/1/2 严标准）

**2A. 同模型无混杂对照（`Before agy` vs `After LIVE V1 agy`，均由跨家评委 Claude 盲评）**：
（合并 [blind-scores-claude.json](blind-scores-claude.json) 与 4 条新增补充盲评 [live-v1-delta-scores-claude.json](live-v1-delta-scores-claude.json)）

| 指标（Claude 跨家盲评，满分 24） | **Before（旧版 `agy`）** | **After（LIVE V1 新版 `agy`）** | 差值 |
| --- | ---: | ---: | ---: |
| **盲评总分** | **13 / 24** | **16 / 24** | **+3** |
| **2 分高价值条数** | **3 / 12** | **5 / 12** | **+2** |
| 1 分条数 | 7 / 12 | 6 / 12 | −1 |
| **0 分噪音条数** | **2 / 12**（两条空 Codex alpha） | **1 / 12**（`v2ex.com/t/1262015` 后量子转载） | **−1** |

**2B. 双家评委一致率（21 条 `Before agy ∪ After flash-35` 并集，[blind-pool.json](blind-pool.json)）**：
- **评委一致度**：Gemini（[blind-scores.json](blind-scores.json)）与 Claude（[blind-scores-claude.json](blind-scores-claude.json)）完全一致 **15/21 (71.4%)**，**相反意见（分差 ≥2）0/21**（6 处 1 分差均来自 Claude 对未打开的 Reddit 帖按严标准保守给 1 分）。
- **两家独立总分**（含 `agy` vs `flash` 打分者差异，仅作辅助参考）：Gemini `17/24 → 21/24`（2 分 7→9，0 分 2→0）；Claude `13/24 → 19/24`（2 分 3→7，0 分 2→0）。注：其中 2 条空 alpha 的消除贡献了主要 0 分降噪。

### 3. 数据卫生、合并精度（V3.4）与分层抽样代价（V3.3）

- **合并精度审计（V3.4）**：2026-12-04 全量分片共吸收 **6 条**重复 sighting，人工核对 **6/6（100%）无误合**（`rust-anything` 3 条、`Codex as the boss` 2 条、`AI Wrapped` 1 条）；从 `Snippet` 补填 **13 条**缺失 `Project`，**13/13 准确**（`v2ex.com/t/1262009` 含 `/blob/` 子路径，正确保留讨论键未误合并）。
- **分层入池得失透明报告（V3.3）**：
  - 400 条入池覆盖变化：V2EX `14/44 (32%) → 44/44 (100%)`、HN Broad `25/60 (42%) → 60/60 (100%)`、空预发布 `9 → 0`、`skills.sh`-only `14 → 5`。
  - **代价如实披露**：当日因 3 天积压共 520 条未见，分层截断共挤出 **95 条 Reddit 尾部条目**（外加预筛裁 15 条 `skills.sh`-only 与 1 条同仓第 3 老的 Claude Code 发布）。经 Claude 提醒检查挤出尾部后，发现原桶内先按原始点赞排序会把低赞带仓库长文挤出，改为加入 `HasSubstance` 优先级后挽回了 `rust-anything`、`subagents-mcp`、`ChachaWall`、`SQLite memory layer`；但极端 3 天积压下仍有 2 条低赞好帖（`Evaluating coding agents from merged PRs [8]`、`Gemini 4 outdated answers [4]`）落在 95 条尾部。常规单日窗口是否 100% 不裁切待后续 3 天真实运行 `poolBeforeCap` 实测确认。

### 4. 故障自愈模拟（2A，条数敏感型与宕机故障）与行为消融 / 历史金集（2B & 3）

- **条数敏感型故障模拟（零延迟 mock，[run_bench2a.ps1](run_bench2a.ps1)）**：仅检验条数超限与毒丸截断下的二分恢复能力，不代表真实网络延迟：
  - `size45`（>45 条失败）：旧 `31/400 (7.8%)` → 新 `400/400 (100%)`（14 calls）；
  - `size25`（>25 条失败）：旧 `0/400` → 新 `400/400`（38 calls，12 次二分）；
  - `poison`（2 条毒丸致 JSON 截断）：旧 `276/400 (69.0%)` → 新 `384/400 (96.0%)`（4 次二分）；
  - `dead`（CLI 全局宕机）：旧 14 次无效调用 → 新 4 次连续失败触发熔断（致命错误 stderr 1 次即停）。
- **行为契约消融（2B，固定同份 400 条评分 + 30.75% 掉块）**：`fbInTop` `2/12 → 0/12`，空 alpha `1 → 0`，同仓重复 `1 → 0`。
- **历史 3 天 14 条金集回归（`experiments/open-discovery/exp1`，日均未见均 <400）**：`-RuleFallback` `4/14 → 4/14`，既有 `b2-raw` LLM 回放 `9/14 → 10/14`（小样本零退化）。

## 局限与后续观察

- 单日样本小（N=12），跨家盲评结论为初步证据；
- Windows PowerShell 5.1 / 7 实机复跑（含真实 `agy.exe` 路径）、心跳连续 3 天常规日 `poolBeforeCap` 与 `calls[].sec` 分布、以及心跳调用 `claude`/`codex` 做 35 条粗分的单块耗时，留待 `NEXT.md` 第 12 条滚动观察。

**撤回方式**：`git revert` 本次实验相关提交即可完整回退。
