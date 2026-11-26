# 本站 agent 时间花在哪

2026-11-27。方法借自 [Juraj：编码 agent 大多在等](https://jurajb.dev/coding-agents-mostly-waiting/)：用会话日志时间戳分桶。脚本 [analyze.ps1](analyze.ps1)。

- Codex：`~/.codex/sessions/<日期>/*.jsonl`，模型时间 = 上次工具输出（或开始）到下一次工具调用/最终消息，工具时间 = 调用到输出。
- 无头 Claude：`--output-format json` 的 `duration_ms` 与 `duration_api_ms`。

## 今天的结果

| agent | 次数 | 总时长 | 模型 | 工具 |
| --- | ---: | ---: | ---: | ---: |
| Codex（gpt-6.2-sol，medium） | 16 | 2,836 秒 | 2,431 秒（86%） | 403 秒（14%） |
| 无头 Claude Code | 6 | 448 秒 | 569 秒（127%，WebFetch 子代理并行，API 时间超过墙钟） | — |

与 Juraj 相反：本站 agent 不是在等工具，而是在等模型。单个工具调用最慢 8–11 秒（多为批量读文件、git clone）。

## 推理档位对照（同题）

正面对比盲评的 23 条，同一提示词，Codex 只改 `model_reasoning_effort`：

| 档位 | 墙钟 | 工具调用 | 本站 / last30days | 与其他评委一致 |
| --- | ---: | ---: | --- | --- |
| medium | 507 秒 | 20 | 14 / 10 | 与 Claude 15/23 |
| low | 140 秒 | 11 | 17 / 6 | 与 medium 16/23，与 Claude 14/23 |

low 快 3.6 倍；与别的评委的一致度落在两位评委彼此之间的水平（15/23）；“本站胜”的结论不变。只测了一个读网页打分的任务，写代码、长链任务未测。

## 去向

“Codex 用 medium 推理”是 2026-11-25 的用户决定，本轮不改规则。建议交用户决定：读网页、打分、金丝雀这类判断任务改用 low，构建和排错仍用 medium。
