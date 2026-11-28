# Gemini 4 Neon 推理档位：自由实验用哪档

2026-11-28。本机新装 Antigravity CLI `agy` 1.5.18（`%LOCALAPPDATA%\agy\bin\agy.exe`，在 PATH 上，Google 账号 OAuth 登录）。`agy models` 列出 `gemini-4-neon-{low,medium,high,xhigh}`；**不指定时默认 high**（`agy -p /effort --model gemini-4-neon` 返回 high）。额度用 `agy -p /quota` 读，不开对话、不耗额度。Gemini 系列一个 5 小时池 + 一个周池，Claude/GPT 模型另一个池。

## 方法

同一题、同一提示词，只换 `--model gemini-4-neon-<档>`，`agy -p --sandbox --output-format json` 无头跑在空目录，产物用隐藏测试打分。脚本 [run.ps1](run.ps1)，原始记录 [results.jsonl](results.jsonl)。

- 题 1 [TASK.md](TASK.md)：URL 归一化去重键（本站 merge-leads 同类需求），隐藏测试 30 条 [hidden-test.mjs](hidden-test.mjs)。
- 题 2 [TASK2.md](TASK2.md)：小型电子表格公式引擎（优先级、右结合、一元负号、区间、惰性 IF、6 种错误按序传播、循环检测），隐藏测试 56 条 [hidden-test2.mjs](hidden-test2.mjs)。两题测试都先用 Claude 写的参考实现跑过全对。

## 结果

| 题 | 档 | 通过 | 墙钟 | 输出 token（含思考） | 折合 5 小时额度 |
| --- | --- | ---: | ---: | ---: | ---: |
| 1 | low | 30/30 | 60 秒 | 5.7k | ≈0.4% |
| 1 | medium | 30/30 | 104 秒 | 11.1k | ≈0.7% |
| 1 | high | 30/30 | 260 秒 | 31.2k | ≈2% |
| 1 | xhigh | 30/30 | 555 秒 | 64.3k | ≈4% |
| 2 | low ×3 | 56/56 ×3 | 113–150 秒 | 12.5–16.8k | ≈1% |
| 2 | medium | 56/56 | 273 秒 | 34.3k | ≈2.3% |
| 2 | high | 56/56 | 720 秒 | 88.7k | ≈6% |
| 2 | xhigh | 56/56 | 995 秒 | 115.6k | ≈8% |

11 次共 39.3 万输出 token，5 小时池 100%→74%、周池 100%→93%，约 1.5 万输出 token 折 1 个百分点（5 小时）；部分并行跑，单次的额度列按 token 比例折算。

## 结论

- 两道有明确规格和验收的编码题上，四档全对，low 连跑 3 次也全对。high/xhigh 多花 6–9 倍 token、5–9 倍时间，没换来任何分数。
- **自由实验派给 Neon 时默认用 medium**（与 [METHOD](../../METHOD.md) 的“写代码、设计实验用 medium”一致），读网页打分、分类、核对这类判断活和规格写死、有隐藏测试的编码活用 low；low/medium 的结果不对再升 high，xhigh 只在 high 也失败时用。一个 5 小时窗口大约够 medium 档 40 次题 2 规模的任务。
- **一定要显式写 `--model gemini-4-neon-medium`（或 low）**：默认 high，同样的活约 2.5 倍消耗。
- 外部资料：Apidog 指南称 Google 建议复杂任务默认 high、high 失败再 xhigh（[来源](https://apidog.com/blog/gemini-4-neon-thinking-levels/)，作者转述，未见官方原文）；ComputingForGeeks 单题测得思考 token 从 LOW 约 1.9k 到 XHIGH 约 22k。本机数据显示在规格清楚的任务上 high 不必要。

## 局限

- 两题都是规格清楚的单文件编码，天花板太低，没能分出档位质量差别；开放式设计、长链多步排错、读外部材料未测。下一步：找一道 low 会失败的题（例如在本仓库真实脚本里修一个需要跨文件推理的 bug），再比 low/medium/high。
- 每档（除 low 题 2）只跑 1 次。
- 本测试只用了 `--sandbox`、默认 Auto 模式，没有用 `--dangerously-skip-permissions`；空目录里写文件和跑 node 没有弹审批。
