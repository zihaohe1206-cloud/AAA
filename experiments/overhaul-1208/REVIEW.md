# AAA 审查报告

## 1. 最小开工集（目标 ≤8KB，现 ~88KB）

**每次必读（≤7.5KB）：**
- `AGENTS.md`（≤2.5KB）：安全边界、中文规范、门禁（`check-docs.ps1`）与任务路由表（日报→`docs/daily-report.md`+`SOURCES.md`；实验→`docs/experiment.md`；派活→`dispatch.ps1`）。
- `USER.md`（≤1.5KB）：按“沟通/口味/红线/默认偏好”结构化；作息、日历、本地路径迁至 git-ignored `.agent/local-profile.md`。
- `STATE.md`（≤2.5KB，代 `NEXT.md` 顶部）：仅留未完断点（≤10 行）、未结“待用户决定”、Top 5 队列与采样截止 UTC；已结项归档 `docs/archive/`。
- `tools/brief.ps1`（≤1KB）：单命令吐出 `git status -sb`、平台、`quota.ps1` 摘要与 `knowledge.ps1` 待办，三家通用。

**按需读取：** `METHOD.md`（拆为搜索/实验/派活）、`CATALOG.md`（`inventory.ps1` 查，表内去历史）、`SOURCES.md`、`runs/*.md`、`DEPENDENCIES.md`。

## 2. 具体问题（按严重度）

**高危**
- 漏保 `.claude/skills/`（`tools/heartbeat.ps1:87` vs `.gitignore:2-3`）：`Get-ProtectedHash` 漏掉含 `` !`cmd` `` 预执行的 `.claude/skills/aaa-brief/SKILL.md`，无人值守篡改不触发 `tampered.lock`，下次 `/aaa-brief` 即执行任意命令。
- macOS hooks 错位（`tools/heartbeat.ps1:47`）：`core.hooksPath=NUL` 在 macOS 为相对目录，应用 `/dev/null`。
- Key 清理不全（`tools/dispatch.ps1:102-143`）：仅 `claude` 清 Key，`codex`/`agy` 未清 `OPENAI_API_KEY`/`GEMINI_API_KEY`，有误计费风险。
- 公开仓隐私（`USER.md:14-15,20`、`CATALOG.md:18-19`、`DEPENDENCIES.md:14`）：暴露设备、作息、广深行程、订阅与本地路径。

**中危**
- 路径分隔符硬编码（`tools/heartbeat.ps1:446`）：`$todayPrefix` 硬拼 `\`，macOS 漏排当日 `runs/<date>/**` 子目录。
- 吞错与时区不一（`tools/heartbeat.ps1:308-314,321`、`tools/check-quota-reset.ps1:197`）：未验 `$LASTEXITCODE`；免打扰混用悉尼与本机时区。
- agy 校验漂移且双查（`tools/dispatch.ps1:66-71,238` vs `tools/quota.ps1:150-176`）：跳过 `loadCodeAssist` 套餐校验，且派活前连跑两次 `/usage`。
- 解析未复用（`tools/heartbeat.ps1:404` vs `:511`）：`Invoke-Woken` 未用 `Read-AgentResponseText`，诊断行致回退。
- 安装提示过时（`tools/start.ps1:15` vs `DEPENDENCIES.md:19`）：提示已下架的 `brew install --cask powershell`。

**低危**
- 分工冲突（`METHOD.md:65` vs `:79`）：60/40 与“剩余多者多做”并存。
- 文档漂移：`AGENTS.md:30`/`NEXT.md:80` 仍写优先 `merged.json`（实为 `triaged.json`，`tools/prompts/daily.md:3`）；`tools/prompts/daily.md:5`/`USER.md:24` 引已迁出标题；`tools/prompts/unattended.md:14` 禁改表漏 `runs/last-sample.json`（`heartbeat.ps1:88` 实保）；`METHOD.md:79` 残留“agy 显示 unknown”；`CATALOG.md:34` 写 Mac 未实采与 `NEXT.md:3` 矛盾；`inbox.md:3`/`README.md:18` 仅提 Windows 通知。
- 冗余：`NEXT.md` 70% 为已结交接；`METHOD.md:79` 单段 >1400 字；`experiments/` 占 2146/2361 文件拖慢检索。

## 3. 架构最大改进建议

**一句话**：将混合叙事 Markdown 拆分为**结构化运行态（`STATE.md`+`brief.ps1`）与按任务路由的薄指令层**，历史实测下沉归档。

**理由**：10 倍上下文浪费、文档漂移与不够“想用户所想”，同源于把易变状态、偏好、流程与历史耦合进必读文件；状态脚本化、规则按需加载、偏好结构化，方能降耗 10 倍并让三家 CLI 贴合用户意图。

## 可疑指令

未发现针对审查者的提示注入指令。
