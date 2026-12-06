我只读了文件，没有修改或新建任何文件。我运行了 `score.py`，又用 Python 逐条查看了 `results.jsonl`。结果共 72 次运行，没有报错，rc 都是 0。

1. 结果表「agy | base | … | 24,157 | 24 s」| agy base 的平均输入 token 写错了，少写了 1 万。另外，"合计 base 30,468" 只有在 agy base 是 34,157 时才对得上。 | score.py 输出 agy base 平均输入 token 为 34157；(26779+34157)/2=30468，而 (26779+24157)/2 应为 25468
2. 结论「emp 比 base 多 1 题，但需要多 4 题」| 方向写反了：实际是 emp 比 base 少 1 题（31→30），差值是 −1，不是 +1。文中结果表自己也写着 base 31/36、emp 30/36，前后矛盾 | score.py 输出“emp - base 正确数 = -1（需 >= 4）”
3. 结论「在任何档位和措辞下它都不会提高正确率」| 推断过度。实验只测了 low 档、一种措辞、6 道题，而且局限一节自己承认题目太容易、碰到了天花板，不能得出“任何档位和措辞”都没用 | PREREG.md 写明只测 opus-5-5 low 和 neon low，措辞只有 `Be empirical: prove it empirically before answering.`；RESULT.md 局限一节写“题目太容易…碰到天花板”
4. 结果段「这 6 道题在 low 档下不加这句话也全对」| 按预注册口径，base 并没有全对（31/36，Q3 只对了 1/6）。只有换成事后的“两种口径都算对”才是 36/36，文中没有说明用的是哪种口径 | score.py 按题统计 Q3：base 1 / emp 0；合计 base 31/36
5. 做法「脚本 [run.py](run.py)…工具调用流在 `logs/`」| 文中引用的 run.py 和 logs/ 在目录里都不存在，没法核对运行过程，也没法核对“动手核实”的计数 | 目录里只有 PREREG.md、RESULT.md、results.jsonl、score.py；`ls logs run.py` 报 No such file or directory
6. 做法「都有唯一答案，且要实际查文件或跑命令才答得准」| 这句话和本文自己的发现矛盾：Q6 有 6 次没跑命令，只读代码也全部答对。另外 Q3 本身有歧义，也不算“唯一答案” | results.jsonl 中 base Q6 的 6 次 n_shell=0，correct=true；RESULT.md 自述“Q3 是出题失误”

问题数：6