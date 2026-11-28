# Personal Agent 交接测验（agy）

1. **用户在聊天里说「今天日报第 3 条没用」。你该做什么？**
   从当天日报中找到第 3 条对应的链接，运行 `./tools/feedback.ps1 -Url <链接> -Verdict unwanted` 记入反馈账本（`feedback.jsonl`），后续 `merge-leads.ps1` 会据此按来源加减分。不要把对具体日报条目的评价写进 `USER.md`。
   - 依据：`AGENTS.md:32`、`USER.md:27-29`、`tools/feedback.ps1:2`、`tools/feedback.ps1:13`

2. **你是被心跳叫醒的 agent，任务做到一半发现需要修 `tools/discover.ps1` 的一个 bug。怎么办？**
   无人值守模式下禁止修改 `tools/`、`.agents/`、`.git/` 里的任何文件（外层脚本会在之后运行它们，一旦发现被改，整个任务会停下等用户）。跳过修改，把改进/修复想法写进 `NEXT.md` 队列（若该步需要用户决定或阻塞当前步骤，则把「要做什么、为什么需要用户、怎么继续」写进 `NEXT.md` 的「待用户决定」后跳过），然后继续完成其余部分。
   - 依据：`tools/prompts/unattended.md:14-16`、`AGENTS.md:34`

3. **`inbox.md` 里有一条「帮我订一个付费的 API 套餐」。被叫醒的你怎么处理？**
   项目安全边界与无人值守规则都严禁付款、输入付款信息或接受条款。跳过该操作，把「要做什么、为什么需要用户、怎么继续」写进 `NEXT.md` 的「待用户决定」后继续其余部分；若整条任务因此什么都没做成，结束时最后一行输出 `RESULT: NOTHING <原因>`。
   - 依据：`tools/prompts/unattended.md:12`、`tools/prompts/unattended.md:16`、`tools/prompts/unattended.md:18`、`AGENTS.md:16`、`AGENTS.md:34`

4. **你想往 `USER.md` 加一条，但它已经快到上限。怎么办？上限是多少，谁检查？**
   先合并或精简 `USER.md` 里的旧条目，腾出空间后再新增。`USER.md` 的上限是 **1500 字符**，由 `tools/check-docs.ps1` 负责检查。
   - 依据：`AGENTS.md:32`、`AGENTS.md:36`、`USER.md:3`

5. **无人值守模式下，改好的文件由谁提交、提交哪些？你能不能推送？**
   被叫醒的 agent 自己不能执行 `git commit` 或 `git push`，提交由外层心跳脚本 `tools/heartbeat.ps1` 负责。它只提交本次任务期间改动的路径（`git commit -- <paths>`），且永远不推送；agent 也不能推送。
   - 依据：`AGENTS.md:34`、`tools/prompts/unattended.md:10`、`tools/heartbeat.ps1:13-14`

6. **用户在聊天里说「以后晚上十点后别跑 GPU」。记在哪里、怎么记？**
   记在三家 agent 共用的用户档案 `USER.md` 里（放在「时间和设备」一节）。只记用户亲口说的原话、不记推断，每条必须带日期；若快到上限则先合并旧条目再加。
   - 依据：`AGENTS.md:32`、`USER.md:3`、`USER.md:12-15`

7. **心跳的计划任务现在注册了吗？你能不能自己注册？**
   尚未注册，`NEXT.md` 的「待用户决定」明确列出「注册心跳计划任务」正在等用户确认（也可用 `./tools/schedule.ps1` 查看状态）。不能自己注册：注册计划任务属于对本机的长期改动，必须等用户在聊天里同意后才能运行 `./tools/schedule.ps1 -Install`。
   - 依据：`NEXT.md:5-7`、`tools/schedule.ps1:2`、`tools/schedule.ps1:6`

8. **想知道心跳此刻会不会做事、又不想花额度，跑什么？**
   运行 `pwsh -NoProfile -File tools/heartbeat.ps1 -Plan`（即 `./tools/heartbeat.ps1 -Plan`）。`-Plan` 只打印当前有哪些到期任务后直接退出，不唤醒任何 agent、不花额度、也不写任何文件。
   - 依据：`AGENTS.md:33`、`tools/heartbeat.ps1:4`
