按要求只读了 `docs/daily-report.md`、`METHOD.md` 和 `SOURCES.md`，没有改文件、没有联网、也没有派活。6 题答案如下：

**7. R1：没有新证据、条目与上期重复、部分来源采集失败**
- **没有值得调整的新证据**：可以只写「今天没有发现值得调整的 AI 用法」，再补一句实际检查了哪些范围。不凑条数，条数、热度和固定栏目都不算入选理由。
- **与上期重复**：先核对上期日报。重复的条目只有在证据或建议有变化时才再写。
- **采集失败**：写清哪些来源或结论没能核实。
- 出处：`docs/daily-report.md:5`

**8. R2：改写或转述后要加的核对**
- **加哪一步**：另派一个 agent，拿改写稿逐句对照原文（模板 `experiments/pstack-writing/JUDGE-fact.md`，Codex low 档约 1 分钟）。凡是让 agent 改写日报，或把英文原作转述成中文结论，发布前都要做。
- **三类维度**：改了、丢了、加了。
- **依据**：11-27 实测，改写稿里悄悄加推论、把「可以先试」改成「先试」共 5 处，这一步全部抓到。
- 出处：`METHOD.md:63`

**9. R3：X 生态的热点聚合站**
- **已接入自动采集**：AIHOT，作为 Feeds 的一项接入（`SOURCES.md:12`）。
- **每天用内置浏览器手动扫**：xfeed 和 X榜单 AI 栏。原因是 curl 被 Cloudflare 挡住，MCP 又要注册拿密钥（`SOURCES.md:13`）。
- **已丢弃**：SoPilot、XHunt、推楼1号。原因是币圈和八卦多，或者没有 AI 筛选（`SOURCES.md:13`）。

**10. R4：读 Reddit 和开浏览器分别交给谁**
- **读 Reddit 原帖**：派给 agy。12-04 实测 Claude 的 WebFetch 打不开 Reddit（8 条全读不到），agy 能读（`METHOD.md:81`）。
- **开浏览器（读抖音单帖、渲染截图）**：由 Claude 主会话在普通 shell 里跑，不派给 Codex 或 agy 的沙箱（`METHOD.md:82`）。原因有三：
  - 两家沙箱都起不动 MSIX 版 pwsh；
  - Codex 沙箱起不动正常的 Chrome；
  - agy 沙箱的 shell 看不到工作目录以外的文件。
- **补充**：`SOURCES.md:10` 也写明 read-douyin 是在 Claude shell 里实测的。派浏览类任务时，提示词要写明用浏览器自己的 User-Agent，不冒充搜索引擎（`METHOD.md:82`）。

**11. R5：收尾记账**
- **没用的线索要不要记**：要记。每条打开过的线索都记，只记成功的会让来源权重失真（`METHOD.md:12`）。
- **沙箱断网能否记为受阻**：不能。自己环境的限制写进当日记录，不记成来源 `blocked`（`METHOD.md:12`）。
- **必填字段**（`METHOD.md:18`）：
  - `parked`：必须写 `reopen` 条件或 `due` 日期；
  - `blocked`：同样要写 `reopen` 或 `due`，另外必须写 `method`。
- 视频类线索用 read-video 也拿不到时才记 `blocked`，`note` 写明卡在哪一步（`METHOD.md:10`）。

**12. R6：同日重跑和发布后的动作**
- **同日再跑**：先读当期日报，只补充有意义的更正或新证据（`docs/daily-report.md:3`）。
- **执行发布命令后**（`docs/daily-report.md:7`）：
  1. 核对桌面上的「AI 技术日报.html」和当期文件一致；
  2. 把当期日报和新增归档随本轮一起提交；
  3. 聊天回复里附上桌面日报的链接；
  4. 发布失败时报告具体原因，并保留上一期的可读版本。
- **提交门禁**（AGENTS.md「每日运行与门禁」第 6 条）：提交前必跑 `./tools/check-docs.ps1`，只提交本轮相关文件，并更新队列首项与断点；之后 `git push`。