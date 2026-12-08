# 2026-12-05（悉尼）

## 无人值守日报

- **输入**：`runs/2026-12-05/triaged.json`（`mergedUtc` 与 `merged.json` 一致，均为 2026-12-06T01:00:11.96Z）。语义粗分全部失败（4 次调用，exit -1/3，`validCount=0`），`mode=rule-fallback`，12 条都是 `IsFallback=true`，按原文独立判断。采样窗口 UTC 2026-12-01 13:38:02 至 2026-12-04 21:07:15，384 项候选。
- **采样不完整**：HF Daily Papers、V2EX 失败；HN、HN Broad、Reddit、YouTube、GitHub Trending 只采到一部分（`sample-summary.json`）。所以没有把 NEXT 开头的采样截止前移，仍停在 UTC 2026-12-01 13:38:02。
- **实际打开**：GitHub 发布页（Claude Code v2.1.337、Antigravity CLI 1.5.24、Pi v1.8.0）、GitHub 仓库（subagents-mcp、warm-worktrees、awesome-design-md）、Hacker News 讨论（warm-worktrees）、Claude Code 官方认证文档。Reddit 原帖没有打开（Claude 的 WebFetch 读不到 Reddit，见 METHOD）。
- **入选**：「`claude -p` 时环境里有 `ANTHROPIC_API_KEY` 就一定用它」。依据是官方文档原文（Authentication precedence 第 3 条），线索来自 subagents-mcp 派活前清 `*_API_KEY` 的做法。本机只读核对：`tools/dispatch.ps1` 第 116–118 行没有清除这个变量，全仓搜不到 `ANTHROPIC_API_KEY`；没有查看本机的环境变量。
- **落选**：Claude Code v2.1.337（`--tools` 回归修复与 auto 模式 exit 1，本项目都不受影响）；Antigravity 1.5.24、Pi 1.8.0（没有需要改做法的地方）；warm-worktrees（本项目不编译，暂缓）；awesome-design-md（推断出来的文件，并非品牌官方出的）；RepoTalk、khatt-predict3（只看了 Reddit 摘要）；Sinter（没打开）；OpenAI alignment、融资文章、endwork.ai（与 AI 用法关系不大）。
- **未能核实**：Codex、Gemini CLI、agy 遇到各自 API 密钥时的计费行为；subagents-mcp 自称的安全保证；Sinter 的 3.1 倍提速；两条 Reddit 原帖。
- **可疑指令**：读到的页面里没有发现针对 agent 的指令。
- **产出**：`reports/2026-12-05.html`、`runs/2026-12-05/ledger-add.jsonl`（12 条）；在 NEXT 队列加了 dispatch 清环境变量的待办（无人值守模式不能改 `tools/`）。

## heartbeat breakpoint (08:07 Sydney)

- job `daily` (daily), agent claude, agent runs 1/2, failed ticks 1/3
- error: verify: fact-check dispatch exit 4 (agy); log .agent/runs/2026-12-05-daily-verify-1
- unfinished steps: write, verify, ledger, publish, commit, notify
- state: `.agent/state/2026-12-05.json`; the next tick resumes here
