1. “| 1 | medium | 30/30 | 74 秒 |” | 墙钟时间写错了 | results.jsonl 中题 1 medium 一行记录的是 `"seconds":104.0`，不是 74
2. “| 1 | low | … 5.7k”“medium … 11.1k”“high … 31.2k” | 题 1 low、medium、high 的输出 token 没有原始数据。由此算出的 ≈0.4%、0.7%、2%，以及“11 次共 39.3 万”里约 4.8 万的部分，都无法核实 | results.jsonl 前两行和题 1 high 一行都没有 outTokens 字段，只有题 1 xhigh 一行有（64275）
3. “11 次共 39.3 万输出 token” | 算不出这个数。有记录的 7 次合计 34.54 万，要补上第 2 条那三个无出处的数才凑到 39.3 万。另外 results.jsonl 实际只有 10 行，“11 次”对不上 | results.jsonl 共 10 行，有 outTokens 的 7 行相加为 345,421
4. “周池 100%→93%”，以及对照表“5 小时 26 点耗周 7 点”、结论“满窗口约 3.7 次就耗尽一周” | 周额度没有任何记录，而且 3.7 次是从 7 个整数点外推出来的，作者自己也承认读数误差约 ±1 点 | run.ps1 只读取 Five Hour 一项；两个 jsonl 都没有周额度字段
5. “一个 5 小时窗口大约够 medium 档 100 次题 2 规模的任务” | 算错了。按文中自己给的每次 ≈2.3%，100/2.3 只有约 43 次 | RESULT.md 表格题 2 medium 一行 ≈2.3%；results.jsonl 中 34,317 token ÷ 每点 1.5 万 ≈ 2.3 点
6. “high/xhigh 多花 6–9 倍 token、5–9 倍时间” | 给的范围比实际窄。和 low 比，题 1 xhigh 的 token 约是 11 倍（64.3k/5.7k），题 1 high 的时间只有约 4.3 倍（260/60） | results.jsonl 与 RESULT.md 表格
7. “Claude … ≈1%（12→13）”“≈2%（8→10→12）”“3 次共 5 点未动周额度（43）” | Claude 的额度数字没有原始记录，周额度“43”也没有出处 | results-others.jsonl 中 Claude 三行的 quota5hBefore/After 都是空字符串 `""`
8. “Codex … 3 次共 4 点未动周额度（63）” | 周额度 63、“未动”都没有记录可查（5 小时额度 39→35 能对上） | results-others.jsonl 只有 5 小时额度字段
9. “脚本 [run-others.ps1]”“[hidden-test.mjs]”“[hidden-test2.mjs]”“[METHOD](../../METHOD.md)”“两题测试都先用 Claude 写的参考实现跑过全对” | 这些文件目录里都没有，也没有参考实现。隐藏测试的条数（30 条、56 条）、评分是否可靠、以及所谓 METHOD 规则都无法核实，目录里也找不到预注册文件 | 目录只有 RESULT.md、TASK.md、TASK2.md、run.ps1 和两个 jsonl
10. “原始记录 [results.jsonl]”与 run.ps1 | 现有脚本写不出前几行的格式，说明实验中途改过脚本或记录方式，文中没有说明 | run.ps1 每行都会写入 task、outTokens、thinkTokens；results.jsonl 前两行和题 1 high 一行没有这些字段
11. “读网页打分、分类、核对这类判断活……用 low” | 推广过头。实验只测了两道规格明确的编码题，局限一节自己也写了“读外部材料未测” | RESULT.md 方法与局限两节
12. “Google 官方文档建议复杂任务默认 high……（[来源](https://apidog.com/blog/…)）” | 链接指向第三方博客 apidog，不是 Google 官方文档，“官方”这个说法没有依据 | RESULT.md 中的链接
13. “部分并行跑，单次的额度列按 token 比例折算” | 并行导致额度读数重叠，“每次占 5 小时”一列实际是折算出来的，不是测出来的，却和 Codex 实测的差值放在同一张表里直接比 | results.jsonl 中题 2 medium、high、xhigh 的 quota5hBefore 都是 "99"，看起来是同时开始的

问题数：13