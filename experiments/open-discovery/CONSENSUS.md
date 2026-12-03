# 三方收敛方案与预注册实验协议（2026-12-04）

综合第一轮三份独立提案（`proposal-agy.md`、`proposal-claude.md`、`proposal-codex.md`）与第二轮交叉批评（`critique-agy.md`、`critique-claude.md`；Codex 第二轮因 `chatgpt.com` 额度接口网络报错未派活），三方在核心架构上高度收敛。

## 一、三方达成的架构共识

1. **先宽收集、再语义评价（解耦收集与筛选）**
   - 收集层以「广谱渠道 + 元数据保留」为主，不再靠写死产品名过滤，也不在落盘前就每源硬截成 12 条。
   - 单日进入粗分层的规模甜点：**≤ 400 条（单源 ≤ 60）**，同时保留 `Snippet`（如 Reddit `selftext` 前 400 字）与 `Engagement` 字段；原始分片照常落盘。
   - 必须修掉当前工程缺陷：**单源失败（及 `yt-dlp` 残留 `$LASTEXITCODE`）不得导致 `discover.ps1` 退出码为 1 而锁死整天心跳**。
2. **新增零登录、免付费、可双平台重放的宽召回源**
   - **HN 广谱无词流**：Algolia `search_by_date` 不限关键词，筛选 `points >= 5` 或 `num_comments >= 3`（既不固化词表，也不像 `points >= 20` 那样误杀刚发布的官方贴）；
   - **Reddit 补正文 + 混合采样**：Arctic Shift 增加 `selftext` 字段，不再纯按赞取 Top 3，改为保留版内高互动帖 + 带实质正文（`selftext >= 200` 字）或外链帖；
   - **V2EX 扩展至 `latest` 全站最新**（单请求约 20–30 条，覆盖中文一线经验与额度实测）；
   - **Lobsters AI（`lobste.rs/t/ai.json`）**：免登录 JSON，工程复盘密度高；
   - **轻量官方与工程博客 RSS/Atom 订阅表（`feeds.json`）**：本机在用工具与核心开源 agent 的 `releases.atom` + 官方/个人工程博客 RSS，每条独立超时容错。
   - **降级处理**：`skills.sh` 只作信号字段不单独占 Top 12 核实位；X、小红书、抖音不强爬、不绕登录/验证码，交互会话可按需补充并落盘为 `source=active` 分片。
3. **修复 `Known` 仓库级键把已知工具新事件沉底的漏洞**
   - `lead-key.ps1` 区分事件级键：`gh-rel:<owner>/<repo>@<tag>`、`gh-issue:<owner>/<repo>#<n>`、`gh-pr:<owner>/<repo>#<n>`、`gh-disc:<owner>/<repo>#<n>`；
   - 讨论帖/文章外链指向已知仓库时，不因仓库在账本里就将整条新讨论判成 `KnownEvent=true` 沉底（只把榜单上重复出现的同一仓库沉底）。
4. **低成本 LLM 批量语义粗分 + 分轨上限配额 + 动态防固化**
   - **单模型 `low` 档**（无工具、纯 JSON 输入/输出、带防注入前言、校验返回 ID、随机打乱顺序、只给粗粒度互动档位 + `cross_source` 标记）；
   - 每条输出：`track`（`official` / `experience` / `tool` / `research` / `noise`）、`score`（0–2）、`entities`（自动抽出新工具/项目实体，跨源出现后动态反哺下一轮发现，7 天未命中自然过期）、`reason`；
   - **分轨上限（非下限，空位按高分回补）**：`official ≤ 4`、`experience ≤ 4`、`tool ≤ 4`、`research ≤ 2` + `exploration ≤ 2`（含账本未见实体或低热新方向），合计产出 12 条精读短名单；
   - 离线/额度不足时自动降级回「规则分轨」；日常运行抽检落选尾样防假阴性。

## 二、预注册实验方案（跑实验前写死，跑完不改口径）

### 实验 1：离线三天回放（`runs/2026-12-01`、`12-02`、`12-03` 既有分片，共 387 条原始线索）

- **对照组**：
  - **A（现行基线）**：现行 `merge-leads.ps1` 排序，每天取前 12（3 天共 36 条）；
  - **B1（同池 + 规则分轨 + 修 Known）**：不调 LLM，仅加分轨上限与 Known 修复，每天取 12 条（量出纯规则改进的上限）；
  - **B2（同池 + LLM `low` 档全量语义粗分 + 分轨上限）**：在完全相同的 387 条池上跑语义粗分，每天取 12 条（量出纯语义粗分的净增益与真实额度开销）。
- **预注册金集（3 天共 12 条代表性高价值线索，覆盖官方变动、一线实测经验、新工具/个人 agent）**：
  - 12-01（4 条）：
    1. `OpenAI gpt-5/o3 12 月 11 日停用`（`PSA: gpt-5, gpt-5-mini, o3 stop working on Dec 11...`）
    2. `Google 搜索历史新增独立 AI 训练退出开关`（`Google adds opt-out from training AI models on your Search and Maps activity`）
    3. `Google Antigravity 撤回自定义 Agent 4 倍扣费`（`Update: Google Antigravity ACP "custom-agent" reverts 4x price increase`）
    4. `What 1,000 Hours of Claude Code Taught Me (15 Lessons)` 或 `inclusionAI/Skill-Venus`（长篇实测经验/技能检索研究）
  - 12-02（3 条）：
    5. `canary`（`Giving an LLM agent 15 tools instead of 3 didn't degrade it (120 runs)`）
    6. `Google 官方允许从 Claude Code 调用 agy CLI`（`Use of the official agy CLI from Claude Code is now explicitly allowed`）
    7. `Prompt cache 90% 流失与开源修复代理`（`Why multi-step coding agents bleed 90% of their prompt cache...`）或 `deliberately removing LLM calls from automated code review`
  - 12-03（5 条）：
    8. `Antigravity 三周本地 5h 与周额度实测`（V2EX：`拉了三周本地使用数据：Antigravity 的 5h 和周额度到底砍了多少？`）
    9. `按完成编码任务而非按 token 测模型成本`（Reddit：`I measured cost per finished coding task instead of per token...`）
    10. `Web-Bench 多 agent 工具 vs 单会话对照`（HN：`Three Claude Code multi-agent tools vs. one plain session on Web-Bench`）
    11. `MCP 服务器认证常见缺陷可致账号接管`（HN：`A common flaw in MCP server authentication may allow account takeovers`）
    12. `PiPiTi (Pi coding agent)` 或 `Linger 本地个人 Agent` 或 `google-labs-code/stitch-skills`（新兴未知 agent / 官方技能库）

### 实验 2：在线 48 小时宽采对照（实时窗口：Group A_live vs Group C_live）

- 同一 48 小时窗口并行运行：
  - **A_live**：现行 `discover.ps1` + `merge-leads.ps1` 前 12；
  - **C_live**：原型宽采脚本（广谱 HN + Reddit 含正文混合采样 + V2EX `latest` + Lobsters AI + RSS/Atom `feeds.json` + GitHub Trending/Trendshift/HF）+ LLM `low` 档全量语义粗分 + 分轨前 12；
- 取 `A_live ∪ C_live` 去重打乱隐去分组与来源方法，由独立评委打开原文盲评（0/1/2 严标准，明确同等认可「可复现工具/发布」「官方能力/政策变动」「带数据或可复做步骤的一线经验」）。

### 通过门槛（全部满足才合入 `tools/`）

1. **召回**：实验 1 中 B2 在预注册金集的召回比 A 至少多 ≥ 3 条（覆盖官方变更 + 实战经验两类漏网）；
2. **精度不退化**：实验 2 盲评总分 C ≥ A，且 0 分噪音条数不高于 A，A 中 2 分好项目不丢；
3. **成本可控**：单日全量粗分消耗不超过任一家 5 小时额度的 **5%**，采样+粗分总耗时可控。
