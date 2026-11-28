# Windows 11 改造 AAA 为 Personal Agent 落地方案调研

> 调研日期：2026-11-29。标明「文档写明」「issue/论坛自述」「推测」。

## 1. 无人值守运行 Claude Code
- **文档写明**（`code.claude.com/docs`，2026）：`claude -p` 非交互运行；`--allowedTools`/`--disallowedTools` 预批准或禁用工具；`--permission-mode dontAsk` 自动拒绝未授权项（另有 `auto`/`bypassPermissions`）；`--max-turns` 限轮次；`--output-format json` 输出含 `result`/`session_id`/`total_cost_usd`。
- **issue自述**（`github.com/anthropics/claude-code`，2026）：`-p` 遇到未预批权限时，旧版/默认会卡死等交互或报 `AbortError` 退出；需配 `--allowedTools`、`--permission-mode dontAsk` 或 `.claude/settings.json` 的 `denyInsteadOfPrompting`。
- **文档写明**（`support.claude.com` / `code.claude.com/docs`，2026）：桌面端本地 scheduled tasks 与远程触发（Remote Control/Dispatch）依赖电脑唤醒且应用打开；睡眠/关闭时跳过，唤醒后仅对近 7 天内最近一次错过补跑 1 次（云端 Routines 则不依赖本机）。
- **对 AAA 的建议**：在 `tools/dispatch.ps1` 调用 Claude 无人值守时固定加 `-p --permission-mode dontAsk --max-turns 15 --output-format json` 并显式传 `--allowedTools`。

## 2. Codex 应用的 Automations
- **issue/文档自述**（`github.com/openai/codex` #24327/#35601/#56550，2026）：`automation.toml` 中 `kind = "heartbeat"` 绑定既有会话持续续跑，而 `cron` 每次新开独立任务；`rrule` 用 RFC 5545 规则定周期；`target_thread_id` 指定续跑的本地线程 UUID。应用关闭或电脑睡眠时不跑且**无补跑策略**（#24327 仍为特性请求），偶发漏跑（#56550）。
- **文档写明**（`developers.openai.com/codex`，2026）：`codex exec -s workspace-write --ask-for-approval never` 在工作区沙箱内免确认执行；`never` 不突破沙箱，越界（如改 `.git`/联网）直接失败。
- **对 AAA 的建议**：不用 Codex 应用内定时，改由外部调度调用 `tools/dispatch.ps1` 触发 `codex exec -s workspace-write --ask-for-approval never`。

## 3. Windows 任务计划程序跑 Agent
- **文档写明**（`learn.microsoft.com/powershell/module/scheduledtasks`，2026）：`New-ScheduledTaskSettingsSet` 的 `-StartWhenAvailable` 错过后开机/可用时补跑；`-WakeToRun` 唤醒睡眠；电池需同时设 `-AllowStartIfOnBatteries` 与 `-DontStopIfGoingOnBatteries`。
- **论坛/issue自述**（Reddit / `learn.microsoft.com`，2026）：选「不管用户是否登录」跑在 Session 0，无法解用户 DPAPI/Windows 凭据管理器导致 CLI 登录态失效；另常见 `PATH` 缺失、静默退出却报 `0x0`。
- **对 AAA 的建议**：新增 `tools/register-heartbeat.ps1` 用 `Register-ScheduledTask`（`Interactive` 仅登录运行 + `-StartWhenAvailable` + 电池双开关），动作写 `pwsh.exe` 绝对路径、设工作目录并重定向日志到 `runs/`。

## 4. 主动通知到用户本人
- **社区实测/文档**（StackOverflow / `smsagent.blog`，2025-2026）：原生 WinRT `Windows.UI.Notifications` 在 Windows PowerShell 5.1 零依赖可用；PowerShell 7 基于 .NET Core，不引 Windows SDK NuGet 无法直接加载 WinRT。
- **文档写明**（`github.com/Windos/BurntToast`，2026）：`BurntToast` 仓库已归档停止维护。
- **文档写明**（`ntfy.sh`，2026）：公共 `ntfy.sh` 经第三方服务器暂存且 topic 默认公开，传敏感摘要需随机 UUID topic 或自建服务。
- **对 AAA 的建议**：建 `tools/notify.ps1`，由 `pwsh` 调用 `powershell.exe -NoProfile` 跑原生 WinRT Toast（全 ASCII 脚本防 5.1 编码坑），不接 `ntfy.sh`。

## 5. 关于用户的共享记忆
- **文档写明**（`github.com/NousResearch/hermes-agent`，2026）：`USER.md` 限 1375 字符、`MEMORY.md` 限 2200 字符，每轮冻结注入；写满不静默截断而是报错，逼 agent 当轮合并精简。
- **文档写明**（`code.claude.com/docs` / `developers.openai.com/codex`，2026）：Claude auto memory 存 `~/.claude/projects/<p>/memory/MEMORY.md`（自动加载前 ~200 行/25KB）；Codex 用 `~/.codex/memories_1.sqlite` 管后台提取队列与摘要，再汇总为 Markdown。两者互相隔离。
- **社区自述**（GitHub / Reddit，2026）：跨 agent 共享多用单一 Git 托管 Markdown + `AGENTS.md`/`CLAUDE.md` 软链或入口指引（或本地 MCP）。
- **对 AAA 的建议**：在仓库根目录建 `USER.md`（硬限 1400 字符），在 `AGENTS.md` 要求三家首轮必读，并设写满报错由 agent 合并的校验脚本。

## 6. Heartbeat「无事不打扰」
- **文档写明**（`docs.openclaw.ai`，2026）：OpenClaw 约定无事时模型只输出 `NO_REPLY` 由运行时拦截静默；旧 `HEARTBEAT.md` 已退役迁入内置 cron scratch。
- **文档写明**（`github.com/NousResearch/hermes-agent`，2026）：Hermes cron 支持预检脚本，末行输出 `{"wakeAgent": false}` 即跳过唤醒 LLM，零 token 静默结束。
- **对 AAA 的建议**：建 `tools/heartbeat.ps1` 先用纯 PowerShell 检查额度（`tools/quota.ps1`）、`NEXT.md` 和新线索，无变化直接退出不唤 CLI；唤醒后若模型只回 `NO_REPLY` 则不弹 Toast。

## 7. 反馈回流
- **文档/自述**（`github.com/simplexai-labs/linger` / `NousResearch/hermes-agent`，2026）：Linger 的 Dreaming 每晚离线读取用户对通知/产出的拒绝与纠正，重写精简行为规则 `rules.md`；Hermes 通过离线/回合后复盘把经验沉淀进 `MEMORY.md` 与技能文档。
- **推测**：AAA 可把「有用/不要」反馈直接落盘结构化账本，并在空闲轮次做离线规则提炼，避免污染主上下文。
- **对 AAA 的建议**：在 `tools/knowledge.ps1` 或新增 `feedback.jsonl` 记录用户对日报/建议的「有用/不要」，每周由定时任务跑一次 Dreaming 复盘更新 `USER.md` 与 `METHOD.md`。
