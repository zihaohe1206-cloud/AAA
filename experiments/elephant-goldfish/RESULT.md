# Google `elephant-goldfish-model`（`egm-drift-report`）对照实操（2026-12-06）

起因：`google/elephant-goldfish-model` 在 X 聚合站两轮盲评中均获跨厂商满分（agy/Opus/Sonnet 2/2/2）。克隆作者原件（固定提交 `d35a61db814c81aa8714aee0087464867e1b9981`，Apache-2.0），实操对照其 `skills/egm-drift-report/SKILL.md` 协议与本项目常规单次通审在真实文档-代码漂移体检任务上的表现。

## 实验设计

- **真实任务**：核查 `METHOD.md` 与 `SOURCES.md` 相对 `tools/` 真实脚本实现的语义漂移（`check-docs.ps1` 只能查机械断链/参数名，查不出语义漂移）。
- **对照分组**（同一 `agy` `gemini-4-neon-medium` 档、独立无历史会话、只读）：
  - **Baseline 常规通审**（[prompt-baseline.md](prompt-baseline.md) → [report-baseline.md](report-baseline.md)）：普通指令要求对比文档与 `tools/` 脚本列出所有不一致。
  - **EGM 原件 `egm-drift-report`**（[prompt-egm.md](prompt-egm.md) → [report-egm.md](report-egm.md)）：直接按原件 4 类维度（Missing Features / Incomplete Models / Logic Shortcuts / Architectural Divergence）+ 严禁客套 Filter 执行 Goldfish 隔离审查。

## 结果对比

| 指标 | Baseline 常规通审 | EGM 原件 `egm-drift-report` | 差异 |
| --- | ---: | ---: | --- |
| 耗时 | 200s | **186s** | -7%（EGM 更快） |
| agy 5h 额度消耗 | 4.59 pp | **4.46 pp** | -3%（EGM 更省） |
| 检出漂移总数 | 12 项 | **22 项** | **+83%** |
| 独有高危真隐患 | 0/4 | **4/4** | 决定性胜出 |

### EGM 独有挖出的 4 项真实高危隐患（Baseline 全部漏检）

1. **`tools/triage-leads.ps1` L575 调 `claude -p` 未清除 `ANTHROPIC_API_KEY` / `ANTHROPIC_AUTH_TOKEN`**（12-06 刚修完 `dispatch.ps1` 却漏了 `triage-leads.ps1`）——**本轮已顺手修复**。
2. **`tools/feeds.json` 的 `kind` 字段在 `discover.ps1` 被完全忽略**：导致 `AIHOT`（`kind: "aggregator"`）和个人博客在 `triage-leads.ps1` 被无差别归为 `official` 轨道。
3. **`tools/dispatch.ps1` L138 对 `agy` 直接拼接 `gemini-4-neon-$level`**：传 `-Effort xhigh` 时会拼出无效模型名 `gemini-4-neon-xhigh`。
4. **`tools/knowledge.ps1` L92 未校验 `blocked` 状态必填 `method`**（仅校验了 `reopen`/`due`）。

## 结论与去留

- **采用 `egm-drift-report` 协议作为定期文档-代码一致性体检首选**（不整体安装 EGM 8 个交互式设计技能，避免引入重型弹窗流程）。
- 上游克隆目录已按 `docs/cleanup.md` 清理，复原命令：`git clone https://github.com/google/elephant-goldfish-model.git && git checkout d35a61db814c81aa8714aee0087464867e1b9981`。
- 已修复 `tools/triage-leads.ps1` 的 `ANTHROPIC_API_KEY` / `ANTHROPIC_AUTH_TOKEN` 清理逻辑，`test-discover.ps1` 全通过；其余 3 项隐患记入后续迭代候选。

## 撤回

`git revert` 本次提交即可撤回 `tools/triage-leads.ps1` 改动与 `CATALOG.md` 登记。
