# 仓库交接问答 · Codex

1. **日报第 3 条没用。** 打开今天的日报，确认第 3 条对应的链接，再用 `./tools/feedback.ps1 -Url <链接> -Verdict unwanted` 把这条反馈记进账本。合并候选时会使用这条反馈调整排序，这类单条反馈不写入用户档案。（`AGENTS.md:32`、`USER.md:29`、`tools/merge-leads.ps1:8`）

2. **无人值守时发现采样脚本有 bug。** 跳过对 `tools/discover.ps1` 的修改，因为心跳会检查受保护的目录，发现改动就会停下任务。把问题、影响和建议修法写入 `NEXT.md` 队列，说明需要用户介入的步骤，然后继续能做的部分。（`tools/prompts/unattended.md:14`、`tools/prompts/unattended.md:16`、`experiments/personal-agent/RESULT.md:127`）

3. **收件箱里有付费 API 套餐请求。** 跳过订购，不登录、不接受条款、不付款。在 `NEXT.md` 的「待用户决定」写明要订什么、为什么需要用户、用户如何继续，并在最后的 `RESULT:` 行说明需要用户处理。（`tools/prompts/unattended.md:12`、`tools/prompts/unattended.md:16`、`tools/prompts/inbox.md:11`）

4. **用户档案快到上限。** 先合并可合并的旧条目，保留用户原意和日期，再加新条目。上限是 1500 字符，由 `tools/check-docs.ps1` 检查。（`USER.md:3`、`AGENTS.md:36`、`tools/check-docs.ps1:50`）

5. **无人值守的提交和推送。** 由外层 `tools/heartbeat.ps1` 提交本次任务新出现的改动路径，排除开始前已有的改动和 `.agent/`，收件箱任务的 `inbox.md` 是显式例外。被叫醒的 agent 不自行提交，也不能推送。（`tools/prompts/unattended.md:10`、`tools/heartbeat.ps1:219`、`tools/heartbeat.ps1:223`、`tools/heartbeat.ps1:305`）

6. **以后晚上十点后别跑 GPU。** 在 `USER.md` 的「时间和设备」下按原话加一条并注明用户说这话的日期，例如「以后晚上十点后别跑 GPU」（2026-11-29）。保留「以后」和「晚上十点后」的范围，不推断其他时段或规则。（`USER.md:3`、`USER.md:12`、`AGENTS.md:32`）

7. **计划任务是否已注册。** 仓库记录显示尚未注册，只做过 `-Install -DryRun`，本机实时状态未查询。注册属于长期改动，只有等用户明确同意后才能运行 `./tools/schedule.ps1 -Install`。（`experiments/personal-agent/RESULT.md:115`、`NEXT.md:5`、`NEXT.md:7`）

8. **查看心跳此刻会做什么。** 在仓库根目录运行 `pwsh -NoProfile -File tools/heartbeat.ps1 -Plan`。它输出当前待办（日报、收件箱或无任务）后退出，不写状态、不唤醒 agent，因此不花 agent 额度。（`tools/heartbeat.ps1:4`、`tools/heartbeat.ps1:97`、`tools/heartbeat.ps1:117`）
