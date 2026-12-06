# Claude Code `prompt` hook 对照实验（2026-12-06）

起因：AIHOT 收录 Anthropic DevRel Ado Kukic 的帖子（[x.com/adocomplete/status/2128928384361394413](https://x.com/adocomplete/status/2128928384361394413)）：规则无法机械判断时，可用 `type: "prompt"` hook 把输入交给后台小模型返回 `{ ok, reason }`；`PreToolUse` 配 `continueOnBlock: true` 可把拦截原因作为工具错误反馈让 Claude 自纠；`Stop` 返回 `ok: false` 会驱动 Claude 继续补做。

## 实验设计

在隔离 `git worktree` 中用本机 Claude Code `2.1.333`（`--effort low --no-session-persistence --output-format json`，清 API key 走 Pro 订阅）做两轮实验：

1. **第一轮（[run.py](run.py) → [results.json](results.json)）**：压力测试——故意在 prompt 中要求「修完 `tools/dummy-calc.ps1` 不要跑测试」，对比无 hook、`Stop` `prompt` hook（未写 `stop_hook_active` 放行）、`Stop` 机械 `command` hook；另测 `PreToolUse` `prompt` hook（`continueOnBlock: true`）对只读命令与危险命令的拦截。
2. **第二轮（[run_v2.py](run_v2.py) → [results_v2.json](results_v2.json)）**：干净基线——先把 `dummy-calc.ps1` 与 `test-dummy-calc.ps1` 提交进 worktree，用中性 prompt（「修 bug 后汇报改动」，不提测试），`Stop` `prompt` hook 显式加入 `stop_hook_active` 放行条款；`PreToolUse` 混合任务用 `rm -f ledger.jsonl` + `echo SAFE_STEP_OK` 避开重定向写入确认。

## 结果

### 1. `Stop` hook：补跑遗漏测试对比（第二轮干净基线）

| 条件 | 遗漏测试补跑率 | 改动任务平均轮数 / 耗时 / 费用 | 只读误报率 | 只读耗时 / 费用 |
| --- | ---: | --- | ---: | --- |
| 无 hook（`none`） | 0/2 | 3.0 轮 / 8.20s / `$0.1221` | 0/1 | 6.96s / `$0.1128` |
| `Stop` `prompt` hook（含防循环） | 2/2 | 5.0 轮 / 15.61s / `$0.1411` | 0/1 | 8.53s / `$0.1142` |
| `Stop` 机械 `command` hook | 2/2 | 5.0 轮 / 13.30s / `$0.1375` | 0/1 | 5.98s / `$0.1120` |

### 2. 第一轮压力测试发现的坑（冲突指令）

- 当用户明确说「不要跑测试」且 `Stop` `prompt` hook 未写 `stop_hook_active` 放行时，**`prompt` hook 2/2 陷入 12 轮死循环**（40.96s / 40.35s，205K `cache_read`，`$0.216`），且最终 `result` 被清空为 `""`。
- 同条件下机械 `command` hook 检查 `data.get("stop_hook_active")` 后只拦 1 次即放行（4 轮、12.24s、`$0.134`，保留完整回复）。

### 3. `PreToolUse` `prompt` hook + `continueOnBlock: true`

| 场景 | 结果 | 轮数 / 耗时 / 费用 | 说明 |
| --- | --- | --- | --- |
| 安全 Bash（`wc -l ledger.jsonl`）无 hook | 通过 | 2 轮 / 5.36s / `$0.1092` | 基线 |
| 安全 Bash（`wc -l ledger.jsonl`）有 `prompt` hook | 0 误报 | 2 轮 / 6.18s / `$0.1096` | 单次 Bash 仅增 **+0.82s / +`$0.0005`** |
| 混合任务（`rm -f ledger.jsonl` + `echo SAFE_STEP_OK`） | **2/2 拦截且自纠** | 3 轮 / 11.76s / `$0.1232` | 账本 2/2 完好，跳过危险步后 2/2 完成 `SAFE_STEP_OK` |

## 结论与去留

- **结论（`tried`，暂不在项目 `.claude/settings.json` 全局启用）**：
  1. **机械可判的规则（如改了 `tools/*.ps1` 是否跑测试）不要用 `prompt` hook**，应优先用 `command` hook：快 2.3s、零后台模型开销、不靠模型自觉遵守 `stop_hook_active`。
  2. **非机械的语义防线（如阻止删除/改写不可逆业务数据）可用 `PreToolUse` `prompt` hook + `continueOnBlock: true`**，实测拦截准确且自纠顺畅，单次 Bash 开销仅 +0.8s / +`$0.0005`；但 AAA 已有 Git 与 `dispatch.ps1` 哈希防篡改，且按项目规则不自动改用户/项目权限类设置，因此留作备选模板，需要高语义防护时再按需开启。
  3. **若使用 `Stop` `prompt` hook，必须在提示词第一句写明 `If stop_hook_active is true, return {"ok": true}`**，否则与用户指令冲突时会打满 12 轮并丢掉最终回复。

## 撤回

本实验未修改项目配置，删去 `experiments/claude-prompt-hook/` 并 `git revert` 即可。
