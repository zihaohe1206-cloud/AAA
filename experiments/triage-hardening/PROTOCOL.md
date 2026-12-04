# 预注册实验协议：宽采后置去重、分层预筛与语义粗分加固（2026-12-04）

## 问题依据（2026-12-04 首次生产无人值守实跑）

今天 09:57（悉尼）首次以新宽采 + `triage-leads.ps1` 产出线上 `runs/2026-12-04/triaged.json`，暴露出 5 个具体、可复现的工程退化：
1. **大块粗分掉块（30.75% 丢失）**：`inputCount=400`、`validCount=277`（`Chunk 3` + `Chunk 4` 约 123 条全部失败，单批 60–66 条 / ~22KB 触发超时或解析失败，两次重试发相同大块白耗 ~8 分钟，总耗时 15 分 25 秒）。
2. **`rule-fallback` 涨分反超 LLM**：`New-RuleRow` 将 `RuleScore=4` 映射到 `TriageScore=4`（Tier 1），且不区分 `is_fallback`，导致未做语义评审的回退条目反超 LLM 评审条目，抢占 Top 12 中的 **4 席（33.3%）**（含两条空发布说明的 Codex alpha）。
3. **空预发布与同仓刷屏**：`openai/codex` 3 天发出 10 个 release，其中 9 个为空壳 alpha（`Release 0.175.0-alpha.21`..`28`、`0.176.0-alpha.1`），且 Top 12 无同仓上限，导致 Codex 两条空 alpha 占据 2/4 `official` 席位，挤出带实质变更日志的 Claude Code `v2.1.336`/`v2.1.335` 与 Antigravity CLI `1.5.22`。
4. **正文项目链接未提取导致跨帖重复 & 无法绕过 Reddit 屏蔽**：17 条 `Project=$null` 的 Reddit/V2EX 线索在 `Snippet` 中明写 `github.com/...` 或 `huggingface.co/...`，其中 `erkamyaman/rust-anything` 在 Reddit 被跨帖 4 次却保持 4 条独立线索，且另有 3 组同标题跨帖（共多出 7 条冗余）；同时由于 `Project` 为空，日报 agent 在 Reddit 直连受阻时无从打开对应 GitHub/HF 原作。
5. **`MaxItems=400` 按 `RuleScore` 硬截断复活了关键词偏见**：当日未见线索 526 条，按 `RuleScore` 截前 400 直接静默丢弃了 126 条，含 **30/44 条 V2EX（68%）**、**11/40 条 Feeds（27.5%）** 及大量非关键词高价值线索（`Introducing Amazon Ergo [r/LocalLLaMA 1154]`、`Ergo (Day 0) on Modelplane`、3 条 `MiniMax M4` 实测反馈、Simon Willison `Grok Build (previously Cursor)`、`MiniCPM5-15B` 本地基准、`Strata on 8 GB GPUs`）。

## 改动范围

仅修改 `tools/merge-leads.ps1`、`tools/triage-leads.ps1` 及回归测试 `tools/test-discover.ps1`（均保持纯 ASCII，兼容 Windows PowerShell 5.1 与 7）：
1. `merge-leads.ps1`：
   - 从 `Snippet` 提取未截断的 `github.com/o/r`、`huggingface.co/...`、`arxiv.org/...` 补填缺失的 `Project`；当提取出的键未在 `ledger.jsonl` 中标为 `Known` 时纳入去重键合并（若已在账本中，保留讨论帖原键防新讨论被标成 `Known=true` 沉底）。
   - 对无 `Project` 的讨论帖按归一化标题（去尾标、去标点、长度 >= 24）合并跨版跨帖重复，保留最长 `Snippet` 与多源标记。
   - 识别空预发布 `IsBarePrerelease`（`gh-rel:` 的 tag 含 `alpha`/`beta`/`rc`/`nightly`/`canary`/`dev`/`pre` 且 `Snippet` 为空、`< 45` 字符或仅 `Release <ver>` 模板），在 `Score` 中施加 `-5` 惩罚并写入字段。
2. `triage-leads.ps1`：
   - 预筛：剔除 `IsBarePrerelease`，`skills.sh Trending`-only 最多保留 5 条，同仓 `gh-rel:` 最多保留 2 条最新非空发布。
   - 分层抽样（当剩余未见数仍 `> MaxItems`）：按主来源 Round-Robin 均衡抽样（源内优先 `cross_source` -> 提取的互动热度 -> `RuleScore` -> 时间），彻底消除 `RuleScore` 关键词硬截断对 V2EX/Feeds/非预设产品名的系统性误杀。
   - `New-RuleRow` 标记 `is_fallback = $true`，回退分上限设为 `3`（永不进入 Tier 1 抢占 LLM `score >= 4` 席位）；`Sort-TriageRows` 将 `is_fallback = $false` 排在回退条之前；`Select-ScoreTieredRoundRobin` 增加**同仓单席上限**（同 `gh:<owner>/<repo>` / `gh-rel:<owner>/<repo>@*` 在 Top N 中最多占 1 席）。
   - 稳定性与分块自愈：默认 `$ChunkSize` 由 `80` 降至 `35`（`agy` 单批提示上限由 `22000` 降至 `12000` 字符）；单块失败（超时、JSON 解析错或 ID 覆盖 `< 70%`）且块长 `> 10` 时，自动二分拆成左右两半重试而非盲目重发同一失败大块；在 `triaged.json` 写出诊断字段（`poolBeforeCap`, `droppedBarePrereleases`, `chunksTotal`, `chunksBisected`, `chunksFailed`, `fallbackCount`）。

## 预注册评测口径（4 项硬指标对照）

1. **基线数据卫生与预筛召回（`runs/2026-12-04` 真实 12 源分片，526 未见线索）**：
   - 重复跨帖数、缺失 `Project` 的 GitHub/HF 线索数、空预发布入池数；
   - `MaxItems=400` 池中 V2EX / Feeds 覆盖率，以及上述 6 组真实非关键词高价值线索（Amazon Ergo、MiniMax M4、Cursor->Grok Build、MiniCPM5 基准、Strata 8GB、并行多任务合并）的入池召回率（前 vs 后）。
2. **故障隔离与可控消融（固定同一份 LLM 评分 + 精确复现今日 30.75% 掉块掩码）**：
   - `rule-fallback` 条目抢占 Top 12 席位数（前：4/12，目标：<= 1/12 且 0 条反超 LLM 4–5 分条）；
   - 空预发布 / 同仓多版本在 Top 12 中的占位（前：2 条空 Codex alpha，目标：0）；
   - 模拟超时/毒丸条目下：旧版原块重试 vs 新版自适应二分重试的 `validCount` 覆盖率对照。
3. **历史 3 天预注册金集回归（`experiments/open-discovery/exp1`，14 条金集）**：
   - `-RuleFallback` 模式与既有 `b2-out` LLM 评分回放均不得退化（`>= 原召回`）。
4. **端到端独立盲评（`runs/2026-12-04` Top 12：今日生产旧版 vs 改进新版）**：
   - 取 `Before Top 12 ∪ After Top 12` 去重打乱隐藏标签，按 `experiments/open-discovery/exp2/JUDGE-blind.md` 的 0/1/2 严标准交由无历史独立评委盲评（总分、2 分条数、0 分噪音数、四轨覆盖）。

## 通过门槛

- 全仓现有测试（含新增回归测试与 `check-docs.ps1`）100% 通过；
- 指标 1 的 6 组非关键词高信号线索入池召回从 `0/6` 升至 `>= 5/6`，空预发布占位降为 `0`；
- 指标 2 固定 LLM 消融下 `rule-fallback` 反超席位降为 `0`，二分恢复显著优于原块重试；
- 指标 3 历史 14 条金集召回零退化；
- 指标 4 独立盲评总分 `After > Before` 且 0 分噪音 `After <= Before`。
