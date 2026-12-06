# Claude Code 技能预执行语法 `!`command`` 对照实验（2026-12-06）

起因：在 AIHOT 近期收录中看到 Anthropic DevRel Ado Kukic 的 Advent of Claude Day 2（[x.com/adocomplete/status/2128161673454489903](https://x.com/adocomplete/status/2128161673454489903)）：在 `SKILL.md` 里写 `` !`command` ``，技能加载前由 Claude Code 先运行 shell 命令并把输出替换进正文，省去一轮工具调用。

## 实验设计

- **真实任务**：AAA 项目开工状态检查——同时获取 `git status -sb`、`git log -n 3 --oneline`、`pwsh -NoProfile -File tools/knowledge.ps1`，用 3 行以内中文回答 3 项客观事实（工作区未提交/未跟踪数、最近提交短哈希、账本 `adopted` 与 `seen` 数）。
- **环境**：`experiments/skill-shell-preprocess/run.py` 基于当前 HEAD 创建两份隔离 `git worktree`，使用本机 Claude Code `2.1.333`（`--effort low --no-session-persistence --output-format json`，清除 `ANTHROPIC_API_KEY` / `ANTHROPIC_AUTH_TOKEN` 走 Pro 订阅）与 `agy` `1.5.25`（`gemini-4-neon-low`）。
- **分组**：
  - **A 组（Baseline 常规技能）**：`.claude/skills/aaa-brief/SKILL.md` 用自然语言要求 Claude 运行上述 3 条命令；显式 `/aaa-brief` 调用，重复 3 次。
  - **B 组（Preprocess 预执行技能）**：`.claude/skills/aaa-brief/SKILL.md` 使用 `` !`...` `` 内联 3 条命令；显式 `/aaa-brief` 调用，重复 3 次。
  - **边界探针 1（无 Bash 权限）**：B 组传 `--tools ""`，检查 `` !`...` `` 是否绕过权限控制。
  - **边界探针 2（自动技能触发）**：B 组不写 `/aaa-brief`，用自然语言请求使用该技能（`--tools Skill,Bash`）。
  - **边界探针 3（agy 兼容性）**：把含 `` !`...` `` 的 `SKILL.md` 放进 `.agents/skills/`，让 `agy -p` 读取并报告所见内容。

复现命令：`python3 -u experiments/skill-shell-preprocess/run.py`，原始数据见 [results.json](results.json)。

## 结果

| 条件 | 次数 | 准确率 | 平均轮数 | 平均耗时 | 平均总输入 token | 平均输出 token | 折算费用（各次） |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| A：常规技能 + `/aaa-brief` | 3 | 3/3 | 2.0 | 6.94s | 34,282 | 241 | `$0.1604` / `$0.1278` / `$0.0520` |
| B：预执行 `` !`...` `` + `/aaa-brief` | 3 | 3/3 | 1.0 | 4.33s | 15,566 | 127 | `$0.1083` / `$0.0056` / `$0.0053` |
| 探针 1：B + `--tools ""` | 1 | 0/1 | 0 | 1.27s | 0 | 0 | `$0`（权限拦截） |
| 探针 2：B + 自动触发（不写 `/`） | 1 | 1/1 | 3 | 6.44s | 45,685 | 166 | `$0.1872` |

### 关键发现

1. **显式 `/skill` 下收益显著**：轮数从 2 轮降到 **1 轮（-50%）**，墙钟耗时从 6.94s 降到 **4.33s（-37.6%）**，总输入 token 从 34,282 降到 **15,566（-54.6%）**，输出 token 从 241 降到 **127（-47.4%）**；热缓存后单次费用从 `$0.0520` 降到 **`$0.0053`（省约 90%）**，且 `cache_create` 为 0。
2. **严格遵守 Bash 权限边界**：`--tools ""` 时直接返回 `Shell command permission check failed for pattern "!`git status -sb`": Permission to use Bash has been denied.`，不会绕过权限，也不会浪费模型调用。
3. **仅适合显式 `/skill` 调用**：不写 `/` 而靠模型自动调 `Skill` 工具时反而升到 3 轮、45,685 输入 token（`$0.1872`），不如常规调用。
4. **agy 不支持该语法**：`agy -p` 读到的是字面文本 `` !`git status -sb` ``，不会预执行。因此含 `` !`...` `` 的技能**不得放进三家共用的 `.agents/skills/`**，必须作为 Claude 专属技能放进 `.claude/skills/`。

## 结论与采用

- **采用（Claude 专属）**：新增 `.claude/skills/aaa-brief/SKILL.md`，在 Claude Code 交互会话输入 `/aaa-brief` 即可 1 轮拿到 Git 状态、最近提交、账本简报和额度概览。
- 修改 `.gitignore`，把 `.claude/skills/` 改为 `.claude/skills/*` 并放行 `!.claude/skills/aaa-brief/`，以便经 Git 同步到 Windows 与 macOS，同时继续忽略 `tools/start.ps1` 生成的共享技能符号链接。

## 撤回

`git revert` 本次提交即可移除 `.claude/skills/aaa-brief/` 并恢复 `.gitignore`。
