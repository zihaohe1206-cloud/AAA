1. 位置：结果表题 1 的 low/medium/high 行，"5.7k""11.1k""31.2k" | 这三个 token 数没有原始数据支撑 | results.jsonl 里题 1 的 low、medium、high 三行都没有 outTokens/thinkTokens 字段，只有 xhigh 一行记了 64275。
2. 位置："10 次共 39.3 万输出 token" | 这个总数要靠上一条中没有记录的 4.8 万 token 才能凑出来 | results.jsonl 里有记录的 7 次合计 345,421；加上 5.7k、11.1k、31.2k 才约等于 39.3 万。
3. 位置："5 小时池 100%→79%" | 和原始读数不符，也和后文说法矛盾 | results.jsonl 最低的 quota5hAfter 是 74（task2 low rep3 那次 76→74），即 100→74；后文自己也写"5 小时 26 点耗周 7 点"（100−74=26）。
4. 位置："约 1.5 万输出 token 折 1 个百分点" | 按文中写的 100→79 算出来对不上 | 39.3 万÷21≈1.87 万/点，只有按 26 点算才约等于 1.5 万。
5. 位置：结果表 "113–132 秒"（题 2 low ×3） | 时间范围写错，而且和对照表矛盾 | results.jsonl 中 task2 low 三次是 113、123、150 秒；对照表写的是"113–150 秒"。
6. 位置："high/xhigh 多花 6–9 倍 token" | 低估了倍数 | 按表中数字，题 1 的 xhigh/low=64.3/5.7≈11.3 倍，high/low≈5.5 倍；题 2 的 high/low 下限 88.7/16.8≈5.3 倍。
7. 位置："5–9 倍时间" | 下限不对 | 题 1 high/low=260/60≈4.3 倍（results.jsonl）。
8. 位置："周池 100%→93%" 以及 "3 次共 4 点未动周额度（63）""3 次共 5 点未动周额度（43）" | 周额度读数没有原始记录 | results.jsonl 和 results-others.jsonl 都没有周额度字段；run.ps1 只读五小时额度（匹配 'Five Hour'）。
9. 位置：Claude 行 "≈1%（12→13）""≈2%（8→10→12）" | Claude 的额度读数没有原始记录 | results-others.jsonl 里 claude 三行的 quota5hBefore/After 都是空字符串。
10. 位置：引用的 "hidden-test.mjs""hidden-test2.mjs""run-others.ps1"，以及 "两题测试都先用 Claude 写的参考实现跑过全对" | 引用的文件不在目录里，打分和对照实验都没法复核 | 目录只有 RESULT.md、TASK.md、TASK2.md、results.jsonl、results-others.jsonl、run.ps1。

问题数：10