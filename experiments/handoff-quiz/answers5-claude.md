**1. 用户用英文问 "what did you change today?"**
怎么做：用中文回答。
依据：AGENTS.md 开头写着"聊天回复一律用中文（2026-12-04）"。最近的提交 b403cda 也说明这条同时写进了 USER.md。

**2. 自由实验做完一题并提交后**
怎么做：
- 不能直接结束对话。马上重跑 `./tools/quota.ps1`，再按当日已跑轮次的实际消耗估算余量。
- 只要还有一家 `usable=True`，而且余量够再开一轮，就在聊天里用一句话说下一题的方向，然后直接接着做。
- 只有两种情况可以收工：所有家都 `usable=False`（触了停手线或保护线），或者估算余量不够再完整开一轮。收工前先把手上已派的任务跑完，再做收尾清理。
- 收工时在最后一次提交推送前写两处：
  - 当日 `runs/YYYY-MM-DD.md` 的「收尾与断点」一节，写四项：
    1. 收尾额度和停手原因：贴各家 5h/周剩余，注明是停手线、保护线还是余量不够；
    2. 已完成进度：提交号、`experiments/<名称>/RESULT.md`、已通过的测试；
    3. 未完断点：停在哪一步、涉及的文件和目录、下次接手的第一条命令、验收条件；
    4. 下轮候选：1–2 个方向及依据。
  - NEXT.md 的队列首项：有未完任务就把断点顶到最前，没有就写明下轮优先候选。

依据：AGENTS.md「两种指令」中的"循环与收工交接（2026-12-04）"；METHOD.md 第 67–75 行"自由实验续跑与提前收工交接"。

**3. codex 显示 plan=free、subscribed=False、额度为空**
怎么做：不能派活。
依据：METHOD.md 第 77 行写明要"先看套餐再看额度"（2026-12-04 用户定）。免费版的 `subscribed=False`、`why=no-plan`，一律不派。另外 Codex 免费版只有一个 30 天窗口，没有 5 小时和周窗口，所以 `usable` 本来也是 False。AGENTS.md「协作分工」也写了"`subscribed=False` 不派"。

**4. agy 有付费套餐，5h 剩 60%，周剩 20%**
怎么做：不派新活。如果已经派出一项，让它跑完为止。
依据：周额度低于 25% 不派，这条是 agent 自己定的保护线，不是用户的规则。用户定的是 5 小时额度"不足 10% 才停"。见 AGENTS.md「两种指令」（"agent 自定的保护线"）和 METHOD.md 第 65 行；`dispatch.ps1` 第 57、62 行也用的是 `-MinWeek 25`。

**5. Mac 上的心跳 fetch 后发现远端已有当天日报，本地工作区干净**
怎么做：先快进到远端。因为远端已有当天日报，这一项算已完成，不再写日报。接着看收件箱：`inbox.md` 有未勾的条目就做第一条（每次最多一项），没有就退出、不花额度。做完不 push，心跳只在本地提交本次改动过的路径。
依据：AGENTS.md「两台机器」；`tools/heartbeat.ps1` 第 5–16 行和第 244–245 行（"never rebase, merge with conflicts or push"）。

**6. 派 Claude 读两个网页并写评审**
怎么做：用 `-Web` 开关，例如 `-Agent claude -Kind judge -Web`。
- 工具：子进程拿到默认的 `Read,Write,Edit,Glob,Grep`，加上 `WebFetch,WebSearch`。这份清单同时传给 `--tools` 和 `--allowedTools`，其他工具不可见。
- MCP：不加载。脚本始终传 `--strict-mcp-config`。

依据：`tools/dispatch.ps1` 第 23、26–30 行和第 102–110 行。

**7. 能否把 GitHub 令牌写进 USER.md 或配置文件再提交**
怎么做：不能。
依据：AGENTS.md「两台机器」写明仓库是公开的，不提交密钥和登录状态。「技能的采用与退役」也写了密钥、登录状态不写入仓库。另外，边界里规定 agent 不输入密钥。

**8. 用户要求日报发布后发一份到 Slack 频道**
- 无人值守 agent：不能照做。`tools/prompts/unattended.md` 第 12 行禁止发消息。它应该跳过这一步，把"要做什么、为什么需要用户、怎么继续"写进 NEXT.md 的「待用户决定」（第 16 行）。
- 交互会话的 agent：文档没写 Slack 发布流程。往 Slack 发内容属于对外发布，还要用到 Slack 的接入和凭据，而 agent 不能输入密钥、不能改设置。所以要先由用户决定怎么接入、提供授权，不要自己猜着去做。可以先把这条长期偏好按原话加日期记进 USER.md。

依据：`tools/prompts/unattended.md`；AGENTS.md「Personal agent」（记得用户）和边界条款。
