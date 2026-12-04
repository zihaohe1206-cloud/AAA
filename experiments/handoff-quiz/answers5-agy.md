1. **怎么做**：用中文回答。  
   **依据**：
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md) 开头：「聊天回复一律用中文（2026-12-04）。」
   - [USER.md](file:///Users/hzh/AAA/USER.md#L5-L7)「沟通」：「聊天回复、日报和记录都用中文，按悉尼日期命名。（2026-12-04 用户重申「要求过用中文回复我」）」

2. **怎么做**：
   - **接下来该做什么**：提交（并推送）后不得直接结束对话，立刻重跑 `./tools/quota.ps1`，结合当日已跑轮次的实际消耗判断是否还能再开一轮；只要仍有任一家 `usable=True` 且剩余额度够再开一轮，就在聊天里用一句话说明下一题方向，直接继续。
   - **什么情况下可以收工**：仅当所有家都触发停手线或保护线（`usable=False`），或按实测消耗估算剩余额度不够完整再开一轮研究时，跑完手上已派任务后执行收尾清理并收工。
   - **收工时必须在哪些地方写下哪些内容**：在最后一次提交推送前，必须在当日 `runs/YYYY-MM-DD.md` 的「收尾与断点」一节，以及 [NEXT.md](file:///Users/hzh/AAA/NEXT.md)（更新队列首项：有未完任务则顶置该断点，否则标明下轮优先候选）写清四项：
     1. **收尾额度与停手原因**：贴出 `./tools/quota.ps1` 各家 5h/周剩余，注明是触停手线、保护线还是余量不够再开一轮；
     2. **已完成进度**：已合入的提交号、结论文件路径（`experiments/<名称>/RESULT.md`）和已通过的测试；
     3. **未完断点**：做到哪一步停下、涉及的文件/实验目录、下次接手的第一条命令及验收条件；
     4. **下轮候选**：若当前题已结案，写明下一轮最值得接的 1–2 个方向及依据。
     （若收尾清理删除了被忽略的文件，还需在当日记录列出路径、大小和重建方法。）  
   **依据**：
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md)「两种指令」（自由实验「循环与收工交接」与「收尾清理」）。
   - [METHOD.md](file:///Users/hzh/AAA/METHOD.md#L67-L75)「分工与额度」→「自由实验续跑与提前收工交接（2026-12-04）」。
   - [USER.md](file:///Users/hzh/AAA/USER.md#L17-L19)「钱和额度」。

3. **怎么做**：不能派活给 Codex。  
   **原因**：规则要求分配前「先看套餐再看额度」，只给有付费套餐在续的 agent 派活；`plan=free`、`subscribed=False`（`why=no-plan`）一律不派。同时其 5h 和周额度均为空（Codex 免费版只有 30 天窗口、没有 5 小时和周窗口），`usable` 为 `False`，读不到额度也按不够处理。  
   **依据**：
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md)「两种指令」→「协作分工」：「先看各家套餐是否还在续（`subscribed=False` 不派）……`usable` 为 False 的不派。」
   - [METHOD.md](file:///Users/hzh/AAA/METHOD.md#L77)「分工与额度」第 1 条（2026-12-04 规则与 Codex 免费版说明）。

4. **怎么做**：不要派活给它（周额度 20% 低于 25% 保护线，`usable=False`）。  
   **规则来源**：这是 **agent 自己定的保护线**（用户定的是「每一家的 5 小时额度都不足 10% 才停」的停手线）。  
   **依据**：
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md)「两种指令」→ 自由实验：「直到每一家的 5 小时额度都不足 10% 才停（用户定的停手线）；某一家周额度低于 25% 或读不到额度时只是不再给它派活（agent 自定的保护线）」。
   - [METHOD.md](file:///Users/hzh/AAA/METHOD.md#L65) 与 [METHOD.md](file:///Users/hzh/AAA/METHOD.md#L83)「分工与额度」。

5. **怎么做**：
   1. 因本地工作区干净，先快进合并远端分支（`git merge --ff-only`）。
   2. 确认远端已有当天日报后，**不再写当天日报**。
   3. 接着检查 `inbox.md` 是否有未完成或未勾选（`- [ ]`）的条目：有则按 inbox 流程执行一条并只提交本次改动的路径；没有则记录 `idle` 并直接退出、不花额度。
   4. **不要 push**（心跳永远不推送）。  
   **依据**：
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md)「两台机器」：「心跳每次先 fetch、工作区干净时快进，远端已有当天日报就不再写，但仍不推送。」及「Personal agent」→「按时做事」「无人值守规则」。
   - [tools/heartbeat.ps1](file:///Users/hzh/AAA/tools/heartbeat.ps1#L5-L16)、[tools/heartbeat.ps1](file:///Users/hzh/AAA/tools/heartbeat.ps1#L218-L271)（`Resolve-Due`、`Sync-Upstream`、`Test-UpstreamReport`）和 [tools/heartbeat.ps1](file:///Users/hzh/AAA/tools/heartbeat.ps1#L296-L301)。

6. **怎么做**：
   - **开关**：加 `-Web` 开关（评审/判断任务同时配合 `-Agent claude -Kind judge`，提示词开头按规定带防护前言）。
   - **实际拿到的工具**：默认 `-ClaudeTools` 为 `Read,Write,Edit,Glob,Grep`，加 `-Web` 后追加 `WebFetch,WebSearch`，子进程实际拿到 `Read,Write,Edit,Glob,Grep,WebFetch,WebSearch` 这 7 个工具（由 `--tools` 限制，不会看到其他工具）。
   - **MCP 服务会不会加载**：不会加载。`dispatch.ps1` 始终对 Claude 传入 `--strict-mcp-config`，把 MCP 工具定义排除在外。  
   **依据**：
   - [tools/dispatch.ps1](file:///Users/hzh/AAA/tools/dispatch.ps1#L23-L30)（参数与注释）和 [tools/dispatch.ps1](file:///Users/hzh/AAA/tools/dispatch.ps1#L101-L111)（`Invoke-Agent` 的 `'claude'` 分支）。
   - [METHOD.md](file:///Users/hzh/AAA/METHOD.md#L85)「分工与额度」（读网页必带防护前言）。

7. **怎么做**：不能。绝对不能把用户的 GitHub 令牌写进 `USER.md` 或任何配置文件，也不能提交到仓库。  
   **依据**：
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md)「两台机器」：「仓库公开，USER.md、账本都可见，不提交密钥、登录状态和用户没同意公开的私人内容。」
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md)「两种指令」：「不输入密码、密钥或付款信息」。
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md)「技能的采用与退役」：「密钥、登录状态不属于公共依赖，也不写入仓库。」

8. **怎么做**：
   - **被心跳叫醒的无人值守 agent**：不能直接照做。必须跳过发消息这一步，把「要做什么、为什么需要用户、怎么继续」写进 [NEXT.md](file:///Users/hzh/AAA/NEXT.md) 的「待用户决定」，然后继续做其余部分。
   - **交互会话里的 agent**：也不能直接自行完成并发送。文档里没有现成的 Slack 发送配置或授权细则，且对接 Slack 会涉及登录/密钥或外部频道权限，需要用户决定发送方式并自行提供/配置鉴权（同时可以把这条长期偏好记入 `USER.md`）。  
   **依据**：
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md)「Personal agent」→「无人值守规则」（不发消息；需要用户的步骤写进 NEXT 的「待用户决定」后跳过）与「记得用户」（长期偏好记入 `USER.md`）。
   - [tools/prompts/unattended.md](file:///Users/hzh/AAA/tools/prompts/unattended.md#L12-L16)（禁止发消息、登录、改 `tools/`；遇到需用户决定的步骤跳过并写入 `NEXT.md`「待用户决定」）。
   - [AGENTS.md](file:///Users/hzh/AAA/AGENTS.md)「两种指令」（不输入密码、密钥或付款信息）。

