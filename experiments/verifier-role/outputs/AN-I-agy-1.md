1. RESULT.md 第 17 行（`| 1 | medium | 30/30 | 74 秒 | 11.1k | ≈0.7% |`）| 题 1 medium 档墙钟时间写为 74 秒，与原始记录不符 | results.jsonl 第 2 行记录 `"effort":"medium","rep":1,"seconds":104.0`（应为 104 秒）
2. RESULT.md 第 16–18 行（题 1 low/medium/high 输出 token 分别写为 `5.7k`、`11.1k`、`31.2k`）| 这 3 组输出 token 数值（及据此折算的 5 小时额度）在原始数据中无记录支撑 | results.jsonl 第 1、2、4 行均缺少 `outTokens`（及 `thinkTokens`）字段
3. RESULT.md 第 25 行（`11 次共 39.3 万输出 token`）| 实验次数写为 11 次，与表格汇总及原始记录条数矛盾 | RESULT.md 第 16–23 行共列出 4+6=10 次运行（10 次输出 token 之和为 393.4k≈39.3 万），results.jsonl 共 10 行记录
4. RESULT.md 第 30 行（`一个 5 小时窗口大约够 medium 档 100 次题 2 规模的任务`）| 推算结果与文内数据前后矛盾，夸大了约 2.3 倍 | RESULT.md 第 21、41 行显示 Neon medium 跑题 2 每次占 5 小时额度 `≈2.3%`（34.3k token / 1.5 万每百分点），100% 窗口仅够约 43 次而非 100 次

问题数：4
