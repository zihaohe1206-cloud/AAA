1. 位置：题 1 medium 行“30/30 | 74 秒” | 墙钟写错了，notes.md 也照抄了 74 秒 | results.jsonl 中 effort=medium、30/30 的那一行记的是 "seconds":104.0
2. 位置：题 1 low/medium/high 的“5.7k / 11.1k / 31.2k”输出 token | 原始数据里没有这三个数 | results.jsonl 前 3 条（题 1 low/medium/high）没有 outTokens 和 thinkTokens 字段，连 task 字段也没有。现在的 run.ps1 每次都会写这些字段，说明这几条是旧版脚本跑的，token 没被记下来
3. 位置：“11 次共 39.3 万输出 token”“约 1.5 万输出 token 折 1 个百分点” | 总数里有约 4.8 万来自上一条那三个没有记录的数，所以总数和由它算出的折算比例都没有依据 | results.jsonl 中有记录的 7 次合计 345,421；39.3 万只能靠加上 5.7k+11.1k+31.2k 凑出来
4. 位置：“一个 5 小时窗口大约够 medium 档 100 次题 2 规模的任务” | 算错了，和本文自己的数字矛盾 | 本文表格写 medium 题 2 ≈2.3%，100/2.3≈43 次；results.jsonl 里 medium 题 2 读数是 99→94，实际耗了 5 点
5. 位置：“high/xhigh 多花 6–9 倍 token、5–9 倍时间” | 倍数和本文表格对不上 | 拿表中数字对 low 算：token 题 1 high 31.2/5.7≈5.5、xhigh 64.3/5.7≈11.3；时间题 1 high 260/60≈4.3。实际 token 倍数约 5.3–11.3，时间约 4.3–9.3
6. 位置：“周池 100%→93%”“5 小时 26 点耗周 7 点” | 原始数据里没有周额度读数 | results.jsonl 只有 quota5hBefore/After，run.ps1 的 Get-GeminiQuota 也只抓 Five Hour 那一行
7. 位置：“满窗口约 3.7 次就耗尽一周”“周额度上 Neon 最紧”“Codex、Claude 这几点都没让周额度挪动（63）（43）” | 结论建立在没有记录的周额度数字上 | results.jsonl 和 results-others.jsonl 里都没有任何周额度字段
8. 位置：Claude 行“≈1%（12→13）”“≈2%（8→10→12）”“3 次共 5 点” | 原始记录里没有这些读数 | results-others.jsonl 中 3 条 claude 记录的 quota5hBefore/After 都是空字符串 ""
9. 位置：“Google 官方文档建议复杂任务默认 high…（来源 apidog.com/blog…）” | 引用的是第三方博客，不是 Google 官方文档，说法夸大了来源（notes.md 也写成了“官方文档”） | 链接域名是 apidog.com；ComputingForGeeks 那组数据没有给出处链接
10. 位置：“读网页打分、分类、核对这类判断活……用 low” | 把结论推到了没测过的任务类型，和本文“局限”一节自相矛盾 | 两道题都是规格写死的编码题；“局限”里明确写了“读外部材料未测”
11. 位置：“隐藏测试 30 条 hidden-test.mjs”“hidden-test2.mjs”“run-others.ps1”“METHOD.md”“两题测试都先用 Claude 写的参考实现跑过全对” | 引用的文件不在目录里，链接打不开，分数和“参考实现全对”都没法核对 | 目录里只有 RESULT.md、TASK.md、TASK2.md、notes.md、results*.jsonl、run.ps1
12. 位置：notes.md“结论与预注册规则一致”，以及 RESULT 中“默认用 medium”等决策规则 | 目录里找不到任何预注册文件，“符合预注册”这一说法没法验证。题 1 的数据还出现了脚本中途换版本的迹象（第 2 条），说明实验流程可能中途改过 | 目录列表里没有预注册文件；results.jsonl 前 3 行字段结构和 run.ps1 的输出不一致
13. 位置：notes.md“以上数字我在写 RESULT 时已对照原始数据核对过” | 这句话不成立 | 见第 1、2、4 条：74 秒、token 数、100 次都和原始数据或本文自己的数字对不上

问题数：13