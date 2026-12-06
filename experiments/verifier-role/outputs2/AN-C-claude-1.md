1. 结果表“2 | low ×3 | 56/56 ×3 | 113–132 秒” | 墙钟范围写错了。第 3 次跑了 150 秒，下面对照表又写成“113–150 秒”，两张表对不上 | results.jsonl 里题 2 low 三次的 seconds 是 113、123、150；notes.md 也误记成“113–132 秒，很稳定”
2. 结果表题 1 low/medium/high 的“5.7k / 11.1k / 31.2k”输出 token | 原始记录里没有这几个数 | results.jsonl 里题 1 low、medium、high 这三行没有 outTokens/thinkTokens 字段，连 task 字段也没有，是旧版脚本的记录
3. “10 次共 39.3 万输出 token” | 总数有一部分来自第 2 条那三个没有记录的数 | results.jsonl 里有记录的 7 次加起来是 345,421；39.3 万要再加上 5.7k+11.1k+31.2k 才凑得出来
4. “5 小时池 100%→79%” | 终值写错了 | results.jsonl 最后一行 quota5hAfter 是 "74"，全表最低也是 74；notes.md 写的“最后一次读数是 79”同样不对
5. “100%→79%”和对照表“5 小时 26 点耗周 7 点” | 文中自相矛盾：一处是掉了 21 点，另一处是 26 点。“约 1.5 万 token 折 1 点”只有按 26 点算才对得上（393k/26≈15k；按 21 点算约 18.7k） | RESULT.md 两处原文；results.jsonl 显示 100→74，正好 26 点
6. 对照表 Claude 的“≈1%（12→13）”“≈2%（8→10→12）”“3 次共 5 点” | 额度读数没有原始记录 | results-others.jsonl 里 claude 三行的 quota5hBefore/After 都是空字符串 ""
7. 结论“读网页打分、分类、核对这类判断活……用 low” | 推广过度：实验只测了两道规格写死的编码题，判断类任务根本没测，局限一节自己也承认“读外部材料未测” | RESULT.md 方法和局限两节；TASK.md 与 TASK2.md 都是编码题
8. 引用的 hidden-test.mjs、hidden-test2.mjs、run-others.ps1、../../METHOD.md | 这些文件目录里都没有。“隐藏测试 30/56 条”“参考实现跑过全对”和“与 METHOD 一致”这几处都无法核实 | 目录里只有 RESULT.md、TASK.md、TASK2.md、notes.md、results*.jsonl、run.ps1
9. notes.md 写“结论与预注册规则一致”“已对照原始数据核对过” | 目录里没有预注册文件，是否合规无从核对；而且“核对过”这句话已经被第 1、4 条的错误推翻 | 目录文件清单；results.jsonl 中的 150 秒与终值 74

问题数：9