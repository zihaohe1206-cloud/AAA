我把 RESULT.md 和 results.jsonl、PREREG.md 逐条对照过，也只读地跑了 score.py 重新出数（没有改动或新建文件）。下面这些地方有问题：

1. 结果表 agy base 行「平均输入 token 24,157」| 数字抄错了，应为 34,157。合计行的 30,468 是按正确值算出来的，所以和这一行对不上 | score.py 输出 agy base 平均输入 token 为 34157；合计行 base 30468 =（26779+34157）/2
2. 结论「emp 比 base 多 1 题，但需要多 4 题」| 方向写反了。实际是 emp 比 base 少 1 题（30 对 31），RESULT 自己的表也是 31/36 对 30/36 | score.py：「emp - base 正确数 = -1」；RESULT.md 合计行 base 31/36、emp 30/36
3. 结论「在任何档位和措辞下它都不会提高正确率」| 推断过度。实验只测了 low 档和一种措辞，局限部分也承认题目碰到了天花板，推不出“任何档位和措辞”都不行 | PREREG.md 只规定了 opus-5-5 low、neon low 和一句固定英文原话；RESULT.md 局限部分说「题目太容易……碰到天花板」
4. 结果「这 6 道题在 low 档下不加这句话也全对」| 和按预注册口径的数据矛盾。base 按预注册只有 31/36，“全对”只在事后放宽 Q3 口径后才成立，文中没有说明这个前提 | results.jsonl 里 Q3 base 有 5 次 correct=false；score.py 输出 Q3 base 1/6
5. 做法「脚本 run.py……工具调用流在 logs/」| 引用的材料在目录里不存在，“没有报错”以外的运行过程（例如是否每次都用新副本）没法核实 | 目录里只有 PREREG.md、RESULT.md、results.jsonl、score.py

问题数：5