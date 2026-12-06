1. 「| 1 | medium | 30/30 | 74 秒 |」| 墙钟写错了 | results.jsonl 中题 1 medium 一行是 "seconds":104.0，不是 74

2. 「| 1 | low … 5.7k」「medium … 11.1k」「high … 31.2k」| 题 1 low/medium/high 的输出 token 在原始记录里查不到，也就推不出这三格的额度折算 | results.jsonl 这三行没有 outTokens 和 thinkTokens 字段（也没有 task 字段），只有 xhigh 一行有 64275

3. 「一个 5 小时窗口大约够 medium 档 100 次题 2 规模的任务」| 算错了。按文中自己的 ≈2.3%/次，一个窗口约 43 次 | RESULT.md 表中题 2 medium ≈2.3%；34317/1.5 万 ≈ 2.3 点，100/2.3 ≈ 43

4. 「high/xhigh 多花 6–9 倍 token、5–9 倍时间」| 倍数范围和数据对不上 | 以 low 为基准：题 1 high token 31.2/5.7≈5.5 倍，xhigh 64.3/5.7≈11.3 倍；题 1 high 时间 260/60≈4.3 倍（results.jsonl）

5. 「读网页打分、分类、核对这类判断活……用 low」| 推得太远。实验只测了两道规格写死的编码题，这类判断任务一道都没测，文中「局限」也承认没测 | TASK.md、TASK2.md 都是单文件编码；RESULT.md 局限：「读外部材料未测」

6. 「Google 官方文档建议复杂任务默认 high……（来源 apidog.com）」| 来源写错了。标成「官方文档」，链接却是第三方博客 | RESULT.md 中的链接是 apidog.com/blog/…

7. 「周池 100%→93%」「未动周额度（63）」「（43）」| 周额度读数在所有记录里都没有。「Neon 周额度最紧」「满窗口 3.7 次耗尽」这些结论都建立在它上面 | results.jsonl 和 results-others.jsonl 只有 quota5hBefore/After，run.ps1 也只读 Five Hour 一项

8. 「Claude Opus 5.5 low … ≈1%（12→13）」「medium ×2 … ≈2%（8→10→12）」| Claude 的额度数字在原始记录里是空的，文中又承认读数里混进了主会话开销、偏高。拿它下「Neon medium ≈ Codex high ≈ Claude medium」这个等式，证据不够 | results-others.jsonl 里 claude 三行 quota5hBefore/After 都是 ""

9. 「隐藏测试 30 条 hidden-test.mjs」「56 条 hidden-test2.mjs」「两题测试都先用 Claude 写的参考实现跑过全对」| 测试文件不在目录里，条数和「参考实现全对」都无法核实 | 目录里只有 RESULT.md、TASK.md、TASK2.md、results*.jsonl、run.ps1

10. 「脚本 run-others.ps1」「与 METHOD 的……一致」| 引用的脚本和方法文件都不在目录里，Codex/Claude 是怎么跑、怎么打分的无从核实 | 目录里没有 run-others.ps1，也没有 METHOD.md

11. 「11 次共 39.3 万输出 token……约 1.5 万输出 token 折 1 个百分点」| 这个总数要靠第 2 条里查不到的题 1 三格 token（共 48k）才凑得出来，记录里能查到的只有 34.5 万 | results.jsonl 中有 outTokens 的 7 行合计 345421

另外：目录里没有任何预注册文件，所以「违反预注册规则」这一项没法核对。上面没有一条是按预注册判定的。

问题数：11