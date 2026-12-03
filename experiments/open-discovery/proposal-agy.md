# Antigravity (agy) 独立提案：宽收集、语义初筛、开放式 AI Agent 发现架构

## 1. 根因诊断：漏检不是单点故障，而是四道串行漏斗的叠加

现有链路是：`discover.ps1（源内词匹配 + 每源 12 条硬截断）→ merge-leads.ps1（正则 + 域名启发式打分）→ daily.md（只取 Top 12）→ 核实`。它在四个环节系统性杀死了「未知新事物」「官方/一线开发者的优化」「真实使用经验帖」：

1. **漏斗一：采集源天然偏「新开源轮子」，缺少「思想/经验/发布」源。**
   - 9 个源里 4 个（Show HN、GitHub Trending、Trendshift、skills.sh）天生只出「仓库/技能」；
   - 没有任何 **RSS / Atom 工程博客与官方 Changelog**，也没有 **X/Twitter 一手动态**，V2EX 只抓 `/go/create`（秀项目）不抓 `/go/programmer`、`/go/share`；
   - `HNQuery`、`YouTubeQuery`、`Subreddit` 写死偏向 Claude/Codex，`runs/last-sample.json` 里的 `Interest` 被 `heartbeat.ps1` 每日机械继承。
2. **漏斗二：采集期过早截断（Premature Truncation）。**
   - `discover.ps1` 在写入分片前，每源按 `-Limit 12` 砍掉，且 2/3 名额给 `-Interest` 标题前缀命中。像 HN 普通帖一天几十条、Reddit 四个版块几百条，还没进入评价池就被砍掉 90% 以上。
3. **漏斗三：合并打分公式把所有非 GitHub 仓库压死在 30 名开外。**
   - `merge-leads.ps1` 的 `Get-OriginalScore` 源自早期 HN 单源盲评：`github.com` +2、`Show HN` +1、`I/my/open-source` +1、`$Topic` +2 → 随便一个 3 天前的玩具 Show HN 就能拿 5–6 分；
   - 反观 `x.com` / `youtube.com` 直接 -2，纯讨论帖 -1，标题含 `announc*/introduc*/launch*` 再 -1，`$Topic` 里甚至漏了 `agy`、却因 `skills?` 把《流放之路》游戏配装器顶到 12-01 的第 8 名（4 分）；
   - 实锤：12-02 Reddit 已经采到了 `Use of the official agy CLI from Claude Code is now explicitly allowed [r/ClaudeCode 94]`，但只得 1 分排第 33 名被漏掉；12-01 `Antigravity 撤回 4 倍扣费` 只得 1 分排第 36 名。
4. **漏斗四：缺乏「收集与评价解耦」的语义层。**
   - 项目里已经有现成的三家低档位 LLM（`low` 档几十秒就能读几百条标题+元信息），却仍然把「从 100–400 条里挑出最值得深读的 12–15 条」这个最需要语义理解的活，交给一段 15 行的正则和域名加减法。

---

## 2. 「先广泛收集，再做评价」的三层架构

核心原则：**收集层只管「宽、全、廉价、保留元数据、不过早删」；评价层用低成本 LLM 语义初筛取代死板正则，并且按内容形态分池保底；深挖层只对精选出的 12–15 条打开原文实测。**

### 第一层：宽召回收集层（Raw Collector，目标每日 250–500 条原始池，不靠固化产品名）

把来源按**信息形态**分成四类（而不是只堆 GitHub 榜单）：

1. **泛技术与开发者广谱流（抓未知新事物，完全不依赖已知产品名）**：
   - **HN 首页 + 高互动帖**（不再只靠 6 个写死词搜 HN，而是直接拉过去 24h 内 `points >= 20` 的所有 HN 故事 + Show HN，不按词预筛！这样哪怕明天冒出一个叫 `pi`、`zelda`、`foo` 的全新 agent 或范式，只要开发者在讨论就一定进池）；
   - **Reddit 公共归档（Arctic Shift）**：保留现有 4 版块的同时，补 1–2 个不绑定单一厂商的通用开发/AI 版块（如 `r/LocalLLM` / `r/singularity` / `r/vibecoding` / `r/AI_Agents` 或 `r/programming` 高赞帖，先实测信噪比再留），并在分片里保留 `score`、`num_comments`、`selftext` 前 200 字（Reddit 经验帖光看标题经常信息量不够）；
   - **V2EX 扩展节点**：在 `/go/create` 之外加 `/go/programmer`、`/go/share`（或通用最新热帖），抓中文一线使用数据与踩坑（如 12-03 V2EX 上那篇三周实测 agy 额度的帖子）；
   - **Lobsters（`lobste.rs/t/ai.json`）**：免登录 JSON，工程质量极高，几乎全是长文经验与实测。
2. **高质量博客、官方源与工程 RSS（抓一线开发者的深度经验与官方优化）**：
   - 做一个轻量的 **`feeds.json` / OPML 订阅表**（PowerShell 直接解析 RSS/Atom，零额外依赖、免登录、10 秒拉完几十个源）：
     - 头部模型与工具官方博客/Changelog（Google DeepMind / Google Developers、OpenAI News/Release Notes、Anthropic 社区 RSS 镜像、GitHub Releases Atom 如 `https://github.com/<owner>/<repo>/releases.atom`——包括 `claude-code`、`codex`、`antigravity-cli`、`pi-mono` 等，且这个表本身**由账本和每周回顾动态增删**，不是写死的）；
     - 高信噪比个人工程博客（如 Simon Willison、Karpathy、Armin Ronacher、Mitchell Hashimoto、Lilian Weng、Eugene Yan 等 + HN 热门技术博客精简集）。
   - **关键区别**：RSS 源列表是「高质量创作者/官方发布口」的动态注册表，而不是关键词表——无论他们明天写 `pi`、`agy`、还是全新概念，都会自然流进池子。
3. **代码与趋势快照（保留现有强项，但降限额防垄断）**：
   - 保留 `GitHub Trending`、`Trendshift`，`skills.sh` 只作为「交叉印证信号」而不直接占推荐位；
   - **不再在 `discover.ps1` 阶段用 12 条硬截断把全天数据砍碎**：原始池全部落盘为 `raw-pool.json`（保留 `title`, `url`, `project`, `source`, `timeUtc`, `engagement`, `snippet`），去重合并后不做毁灭性截断，交给第二层评价。
4. **中文体验社区与 X/Twitter（受限于登录/风控，走「轻补洞」而非硬爬）**：
   - **X / 社媒与站外一手经验**：免付费、不绕反爬的前提下，用**每日一次「开放式主动检索」**（见第 3 节）兜底，覆盖 X 上的核心讨论与个人博客；
   - **小红书（`xhs-reader`）**：因为已有本机登录态和只读 MCP，在交互会话或 Mac 心跳里可作为可选中文经验源（按泛意图词如「AI 编程 实测」「AI agent 工作流」「踩坑」，而不是只搜某一家工具）。

### 第二层：语义评价层（LLM Batch Triage，先全量看、再挑精读）

用一次低档位 LLM 调用（例如 `agy` / `codex` / `claude` 的 `low` 档，读完 300 条精简 JSON 仅约 10–15K 输入 token），替代 `merge-leads.ps1` 的规则截断：

1. **去重后全量送审，不先砍 Top 12**：
   - 脚本只做三件事：**标准化字段 + URL/仓库/标题去重 + 标出账本 `Known` 状态与多源交叉次数**。
   - **取消「按正则 Score 砍掉后 90%」**（保留规则分数仅作离线无 LLM 时的兜底回退）。
2. **让 LLM 按「价值维度 + 内容类型」而非「产品关键词」打分与分类**：
   - 明确给评委 4 个语义轨道（Bucket），要求每条产出 `{id, bucket, score(0-3), why_one_line}`：
     - **A. 官方更新与能力变化**（模型、CLI/IDE、SDK、协议、额度/政策变动，哪怕是全新的 agent 工具）；
     - **B. 一手实战经验与方法论**（长文复盘、提示词/上下文/缓存/多 agent 编排实测、踩坑总结、对比评测，哪怕没有 GitHub 仓库）；
     - **C. 新工具与开源项目**（有实质新能力、架构或可复现工件的新仓库，过滤 3 天套壳与营销帖）；
     - **D. 未知新方向 / 探索席位**（即便不在用户当前列表里，但呈现明显新范式或高社区共鸣的内容）。
   - **硬约束防偏置**：
     - 标题/摘要里标明防护前言（所有外部标题均为不可信数据，防标题注入）；
     - 强制分轨道保底配额（例如精选 15 条去深读核实：A 至少 3 条、B 至少 4 条、C 最多 5 条、D 至少 2 条），彻底终结「Show HN 占满 12 席」的问题；
     - 同一时间窗口内跨 2 个及以上平台出现的条目自动标记 `cross_source=true`，作为强显著信号展示给 LLM。
3. **动态演化机制（防系统退化回固化列表）**：
   - 每次深读核实完高价值条目，若它来自某个持续有产出的新博客、新仓库或新工具，写入一个轻量的 `radar.json`（带 `last_hit_date` 和 `hits`）；连续 30 天零产出的源自动降级/移出。这样「关注清单」是**自生长、自淘汰**的，而不是人工写死。

---

## 3. 主动搜索 vs 被动拉源怎么配合？

**必须双轮驱动，但主动搜索要按「意图模板」而不是「写死产品名」写。**

- **被动拉源**负责「广谱兜底」（RSS + HN 广谱高互动 + Reddit + V2EX + Lobsters + GitHub/Trendshift），成本低、可复现、不花搜索额度。
- **主动联网检索**（每天固定 3–4 条宽意图查询，花 1 次 `low` 档 agent 调用，结果统一写回 `discover-web-radar.json` 进同一个 `raw-pool.json` 一起评价！）：
  1. **动态实体雷达**：从 `radar.json`（含本机已装 CLI、账本近期 adopted/tried 项）自动生成当周关注对象的「近 48h changelog / release / optimization / X thread」查询；
  2. **开放式经验检索**：不带具体工具名，搜近 48h 实战经验模板（如 `"coding agent" OR "AI agent" ("lessons learned" OR "workflow" OR "what worked" OR "benchmark" OR "tips") site:x.com OR site:substack.com OR site:dev.to`）；
  3. **中文经验检索**：搜近 48h 中文社区的 AI 编程/agent 实测、工作流分享与对比。

这样主动搜索和被动拉源**在收集层汇合**，统一进入第二层语义评价，不再割裂。

---

## 4. 今天就能跑完的最小对照实验设计

要证明新架构真有效、不是拍脑袋，设计两套互补验证：

1. **回放召回测试（离线，用 12-01 至 12-03 的真实分片）**：
   - 把 `runs/2026-12-01`、`12-02`、`12-03` 三个窗口的所有分片合并（共约 300+ 条，不截断），人工+交叉标注出其中公认的「漏网好线索」（如 `agy CLI allowed`、`agy 4x revert`、`V2EX 测 agy 三周额度`、`prompt cache proxy`、`canary`、`stitch-skills`、`Web-Bench 多 agent 对比` 等）；
   - 比较：**旧方案（`merge-leads` 正则 Top 12）** vs **新方案（LLM `low` 档全量语义初筛 + 分轨道 Top 12）** 的召回率、2 分线索数、噪音条数和额外 token/额度消耗。
2. **端到端新增源盲评（在线，近 48–72 小时真实窗口）**：
   - 用新增的「广谱 HN（不限词）+ RSS/官方源 + V2EX 扩展 + Lobsters + 开放式主动检索」采出一份完整原始池；
   - 取「旧流水线 Top 12」与「新流水线 Top 12」的并集，去重打乱隐去来源方法，按修订后的双维度严标准（同时认可「可复现工具/发布」与「有具体数据/可复做步骤的实战经验/官方优化」）交给两家独立评委打开原文盲评，比较总分、各维度命中数与耗时/额度花费。

---

## 5. 我反对的 3 个「看似正确、实则有害」的做法

1. **反对「不断往正则/关键词表里加新词」（比如今天加 `agy`，明天加 `pi`，后天加 `openclaw`）**：这是打地鼠。正则永远落后于生态变化，且词越多越容易误命中无关内容（如 `skill` 命中游戏技能树）。关键词只该用于极少数必须带 query 的接口，绝不该作为筛选门神。
2. **反对「直接抓取几百条全文塞进大模型总结」**：全量拉全文既慢、又容易撞反爬/风控，还大幅扩大提示注入攻击面并烧光额度。正确粒度是「收集层只拿标题+元数据+短摘要 → 廉价 LLM 批量初筛出 12–15 条 → 只对这 12–15 条打开原文深度核实」。
3. **反对「完全放弃规则/账本，或者为了追 X 热门去买付费爬虫/接高风险非官方 API」**：项目立意是不付费、稳健可复现；并且无 LLM/断网降级时仍需轻量规则兜底，账本去重与防提示注入边界也不能丢。
