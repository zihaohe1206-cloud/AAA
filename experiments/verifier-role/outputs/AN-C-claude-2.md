我逐条把 RESULT.md 和 results.jsonl、results-others.jsonl、run.ps1、notes.md 对过了，下面是查到的问题。

1. 结果表“1 | medium | 30/30 | 74 秒” | 墙钟和原始记录不符，notes.md 只是照抄了这个错数 | results.jsonl 中 medium 题 1 是 `"seconds":104.0`
2. 结果表题 1 low/medium/high 的输出 token“5.7k / 11.1k / 31.2k” | 原始记录里没有这三个数，属于无据数字；“39.3 万”总数也依赖这三个数，同样无法核实 | results.jsonl 前 3 条题 1 记录（low/medium/high）都没有 outTokens 字段，有记录的 7 条加起来约 34.5 万
3. “一个 5 小时窗口大约够 medium 档 100 次题 2 规模的任务” | 算错了。按文中每次 ≈2.3% 算，只够约 43 次 | RESULT.md 表格“2 | medium | … | ≈2.3%”，100/2.3≈43
4. “high/xhigh 多花 6–9 倍 token、5–9 倍时间” | 倍数范围和数据对不上 | 题 1 xhigh 对 low 的 token 是 64.3k/5.7k≈11 倍，题 1 high 是 31.2/5.7≈5.5 倍；时间上题 1 high 是 260/60≈4.3 倍（results.jsonl）
5. “周池 100%→93%”以及“5 小时 26 点耗周 7 点”“周额度最紧…约 3.7 次耗尽” | 周额度读数没有任何原始记录，run.ps1 也只读 Five Hour | run.ps1 的 Get-GeminiQuota 只匹配 `Five Hour`；results.jsonl 没有周额度字段
6. Claude 那几行“≈1%（12→13）”“≈2%（8→10→12）”“3 次共 5 点未动周额度（43）” | 额度读数没有原始记录支撑 | results-others.jsonl 三条 claude 记录的 quota5hBefore/After 都是 `""`
7. Codex“未动周额度（63）” | 周额度数值没有记录 | results-others.jsonl 里没有周额度字段
8. “Google 官方文档建议复杂任务默认 high…（来源 apidog.com/blog…）” | 把第三方博客说成了 Google 官方文档，来源归属不对 | RESULT.md 给的链接是 apidog.com，不是 Google 域名
9. “读网页打分、分类、核对这类判断活…用 low” | 推广过头：这类任务根本没测过，和文中局限一节自相矛盾 | RESULT.md 局限：“开放式设计…读外部材料未测”；只有两道编码题的数据
10. “两题测试都先用 Claude 写的参考实现跑过全对”以及 hidden-test.mjs、hidden-test2.mjs、run-others.ps1、METHOD.md 的链接 | 文中引用的文件目录里都没有，打分和参考实现的说法无法验证 | 目录里只有 RESULT.md、TASK*.md、notes.md、两个 jsonl 和 run.ps1
11. notes.md“结论与预注册规则一致”，以及整体结论 | 目录里没有预注册文件，“符合预注册”这个说法没法核对，作者备注里“已对照原始数据核对过”也和第 1–2 条的错误矛盾 | 目录里没有 prereg 类文件；见第 1、2 条

问题数：11