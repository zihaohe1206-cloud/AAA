已完成「写日报」对应的开工只读阅读，以下为 6 题的答案与出处：

7. **R1**：
   - **没有值得调整 AI 用法的新证据**：可以只写「今天没有发现值得调整的 AI 用法」，补一句实际检查的范围。
   - **与上期重复的条目**：核对上期日报，重复条目只在证据或建议有变化时再写。
   - **部分来源采集失败**：写清哪些来源或结论未能核实。
   - **出处**：[docs/daily-report.md](file:///private/var/folders/c5/p0l0m6b11bd503hh9d8x2fd00000gn/T/te-76nnhneb/AAA/docs/daily-report.md#L5)（`docs/daily-report.md:5`）

8. **R2**：
   - **必须增加的核对**：另派一个 agent 逐句对照原文（模板 `experiments/pstack-writing/JUDGE-fact.md`）。
   - **三类维度**：「改了、丢了、加了」。
   - **出处**：[METHOD.md](file:///private/var/folders/c5/p0l0m6b11bd503hh9d8x2fd00000gn/T/te-76nnhneb/AAA/METHOD.md#L63)（`METHOD.md:63`）

9. **R3**：
   - **已接入自动采集（1 个）**：AIHOT（作为 Feeds 的一项接入，用匿名 REST/RSS/MCP、`linkFrom: description` 取原帖链接）。
   - **每天用内置浏览器手动扫一遍（2 个）**：xfeed、X榜单 AI 栏（因 curl 被 Cloudflare 挡住、MCP 要注册拿密钥）。
   - **已丢弃不再采用（3 个）**：SoPilot、XHunt、推楼1号（币圈和八卦多，或没有 AI 筛选）。
   - **出处**：[SOURCES.md](file:///private/var/folders/c5/p0l0m6b11bd503hh9d8x2fd00000gn/T/te-76nnhneb/AAA/SOURCES.md#L12-L13)（`SOURCES.md:12-13`）

10. **R4**：
    - **需要读 Reddit 原帖**：派给 **agy**。原因：实测 Claude 的 WebFetch 打不开 Reddit（8/8 条读不到），agy 能读。
    - **需要开浏览器（读抖音、渲染截图）**：由 **Claude 主会话在普通 shell** 跑，不派给 Codex 或 agy 沙箱。原因：两家沙箱都起不动 MSIX pwsh，Codex 沙箱起不动正常 Chrome，agy 沙箱的 shell 看不到工作目录外的文件。
    - **出处**：[METHOD.md](file:///private/var/folders/c5/p0l0m6b11bd503hh9d8x2fd00000gn/T/te-76nnhneb/AAA/METHOD.md#L81-L82)（`METHOD.md:81-82`）

11. **R5**：
    - **没用的线索要不要记**：要记，每条打开的线索都记（包括没用的），只记成功会让权重失真。
    - **本地沙箱断网打不开能否记为来源受阻**：不能。自己环境的限制（如沙箱断网）写进当日记录，不记成来源 `blocked`。
    - **必填字段**：
      - 搁置（`parked`）：必须写 `reopen` 条件或 `due` 日期。
      - 受阻（`blocked`）：必须写 `reopen` 条件或 `due` 日期，且写 `method`。
    - **出处**：[METHOD.md](file:///private/var/folders/c5/p0l0m6b11bd503hh9d8x2fd00000gn/T/te-76nnhneb/AAA/METHOD.md#L12) 与 [METHOD.md](file:///private/var/folders/c5/p0l0m6b11bd503hh9d8x2fd00000gn/T/te-76nnhneb/AAA/METHOD.md#L18)（`METHOD.md:12, 18`）

12. **R6**：
    - **同日再次运行**：先读当期，只补充有意义的更正或新证据。
    - **发布后核对与交付动作**：核对桌面日报与当期文件一致；把当期和新增归档随本轮提交；在聊天反馈中链接桌面日报（失败时报告具体原因并保留上一期可读版本）。
    - **出处**：[docs/daily-report.md](file:///private/var/folders/c5/p0l0m6b11bd503hh9d8x2fd00000gn/T/te-76nnhneb/AAA/docs/daily-report.md#L3) 与 [docs/daily-report.md](file:///private/var/folders/c5/p0l0m6b11bd503hh9d8x2fd00000gn/T/te-76nnhneb/AAA/docs/daily-report.md#L7)（`docs/daily-report.md:3, 7`）
