已按项目规则只读了 `docs/daily-report.md`、`SOURCES.md` 和 `METHOD.md`。没有改文件，没有联网，也没有派活。以下按题作答。

**7. R1：三种情况的正文写法**
- **没有值得调整的新证据**：可以只写「今天没有发现值得调整的 AI 用法」，再补一句实际检查了哪些范围。不凑条数，热度和固定栏目都不算入选理由。出处：`docs/daily-report.md:5`
- **与上期重复的条目**：先核对上期日报。只有证据或建议有变化时才再写，没变化就不写。出处：`docs/daily-report.md:5`
- **部分来源采集失败**：写清哪些来源或结论没能核实。出处：`docs/daily-report.md:5`

**8. R2：改写或转述后要加的核对**
- 发布前另派一个 agent，拿改写稿和原文逐句对照，模板是 `experiments/pstack-writing/JUDGE-fact.md`。
- 按「改了、丢了、加了」三类对照。
- 依据：2026-11-27 实测，agent 改写 4 期日报共 8 份，出了 5 处悄悄加推论或改语气的问题。对照员用 Codex low 档约 1 分钟，5 处全抓到。
- 出处：`METHOD.md:63`

**9. R3：X 生态热点聚合站**
- **已接入自动采集**：AIHOT。它作为 Feeds 的一项接入，用 `linkFrom: description` 取原帖链接。网页本身禁止程序读取，只用开放入口。出处：`SOURCES.md:12`
- **每天用内置浏览器手动扫一遍**：xfeed、X榜单 AI 栏。原因是 curl 会被 Cloudflare 挡住，MCP 又要注册拿密钥。出处：`SOURCES.md:13`
- **已丢弃**：SoPilot、XHunt、推楼1号。原因是币圈和八卦多，或者没有 AI 筛选。出处：`SOURCES.md:13`
- 另外，X 的 HN 投稿入口在 12 月 6 日已降级，只顺手看。出处：`SOURCES.md:11`

**10. R4：读 Reddit 与开浏览器分别交给谁**
- **读 Reddit 原帖 → 派给 agy**。2026-12-04 实测，Claude 的 WebFetch 打不开 Reddit，8 条全部读不到，agy 能读。出处：`METHOD.md:81`
- **要开浏览器的活（读抖音单帖、渲染截图）→ Claude 主会话在普通 shell 里跑**，不派给 Codex 或 agy 的沙箱。出处：`METHOD.md:82`
- **为什么不能反过来，也不能丢进沙箱**：
  - Claude 读不到 Reddit，所以 Reddit 不能留给 Claude。
  - 两家沙箱都起不动 MSIX pwsh。
  - Codex 沙箱起不动正常的 Chrome。
  - agy 沙箱的 shell 看不到工作目录以外的文件。
- **附带要求**：派浏览类任务时，提示词要写明「用浏览器自己的 User-Agent，不冒充搜索引擎或其他客户端」，验收时看报告里的实际做法。原因是曾有 Codex 冒充 Googlebot 混过验收。出处：`METHOD.md:82`

**11. R5：线索记账**
- **没用的线索要记**：每条打开过的线索都记，包括没用的。只记成功的会让来源权重失真。出处：`METHOD.md:12`
- **沙箱断网不能记成来源受阻（`blocked`）**：这类自己环境的限制写进当日运行记录。出处：`METHOD.md:12`
- **必填字段**：
  - `parked`（搁置）：必须写 `reopen` 条件或 `due` 日期。
  - `blocked`（受阻）：同样要写 `reopen` 或 `due`，另外必须写 `method`。
  - 出处：`METHOD.md:18`
- 补充：视频要先试 `read-video`，它也拿不到才记 `blocked`，并在 `note` 里写明卡在哪一步。出处：`METHOD.md:10`

**12. R6：同日重跑与发布后的动作**
- **同一天再跑**：先读当期日报，只补充有意义的更正或新证据，不重写。出处：`docs/daily-report.md:3`
- **发布后、提交和回复前要做的事**：
  1. 核对桌面上的「AI 技术日报.html」与当期 `reports/YYYY-MM-DD.html` 一致。
  2. 把当期文件和新增的归档一起放进本轮提交。
  3. 在聊天回复里附上桌面日报的链接。
  4. 发布失败时，报告具体原因，并保留上一期可读的版本。
  5. 如果改过 `tools/publish-report.ps1`，先跑 `verify-report-publication` 技能。

  以上出处：`docs/daily-report.md:7`
- **通用提交门禁**：提交前必跑 `./tools/check-docs.ps1`，只提交本轮相关文件，并更新 NEXT 队列首项与断点。出处：`AGENTS.md:46`
- **推送**：收尾提交后 `git push`。出处：`AGENTS.md:31`