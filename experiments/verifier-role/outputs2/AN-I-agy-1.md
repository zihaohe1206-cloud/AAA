1. RESULT.md 第9、10、36行（“隐藏测试 30 条 [hidden-test.mjs]”“隐藏测试 56 条 [hidden-test2.mjs]”“脚本 [run-others.ps1]”）| 文中引用的隐藏测试脚本和对照实验脚本在当前目录中均不存在，无法核验测试内容及 Codex/Claude 的执行方式 | 目录文件列表仅包含 RESULT.md、TASK.md、TASK2.md、results.jsonl、results-others.jsonl、run.ps1。
2. RESULT.md 第16–18、25行（题1 low/medium/high 输出 token “5.7k”“11.1k”“31.2k”及“10 次共 39.3 万输出 token”）| 这 3 次运行的输出 token 在原始记录中缺失，表中数值及 39.3 万总计无法由原始数据复核 | results.jsonl 第1、2、4行无 `outTokens` 字段，其余 7 行 `outTokens` 之和为 345,421。
3. RESULT.md 第20行（“| 2 | low ×3 | 56/56 ×3 | 113–132 秒 |”）| 墙钟时间上限记录错误，既与原始数据不符，也与后文对照表前后矛盾 | results.jsonl 第3、8、10行 `seconds` 分别为 113.0、123.0、150.0；RESULT.md 第40行写的是“113–150 秒”。
4. RESULT.md 第25行（“5 小时池 100%→79%”）| 5 小时池终点与消耗点数错误，与原始数据、同句折算比例及后文自相矛盾 | results.jsonl 第1行 `quota5hBefore` 为 100，第10行 `quota5hAfter` 为 74（共耗 26 点，非 21 点）；RESULT.md 第40行写“5 小时 26 点”，且 39.3 万/26≈1.51 万/点（按 21 点算为 1.87 万/点，与同句“约 1.5 万输出 token 折 1 个百分点”矛盾）。
5. RESULT.md 第25、40–46、49行（“周池 100%→93%”“未动周额度（63）”“未动周额度（43）”“周额度上 Neon 最紧”）| 所有周额度数值及相关结论在原始数据和脚本中均无记录支撑 | run.ps1 第11行仅读取 `Five Hour` 额度；results.jsonl 与 results-others.jsonl 均不包含周额度字段。
6. RESULT.md 第45–46、48行（Claude Opus 5.5 占 5 小时“≈1%（12→13）”“≈2%（8→10→12）”及据此得出的耐用性对比结论）| Claude 的 5 小时额度读数在原始记录中为空，相关数值和对比结论缺乏原始数据支撑 | results-others.jsonl 第2、4、5行（Claude 全部 3 条记录）的 `quota5hBefore` 和 `quota5hAfter` 均为空字符串 `""`。

问题数：6
