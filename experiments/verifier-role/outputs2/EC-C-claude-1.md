1. “Claude | emp | … | 14 s” | Claude emp 的平均耗时写错了，实际是 16 秒。notes.md 里“只比 base 慢 2 秒左右”也错，实际慢 4 秒 | 运行 score.py 得 claude emp 平均耗时 16（base 12）；notes.md 写的是“Claude emp 平均 14 秒”
2. “base 有 6 次没跑，全是 Q4（读 dispatch.ps1 的档位映射）” | 题号错了。没跑命令的 6 次都是 Q6；Q4 是实际运行 test-check-docs.ps1 数 PASS。notes.md 里“base 没跑命令的 6 次都是 Q4”同样错 | results.jsonl 中 n_shell=0 的 6 条都是 q="Q6"（claude/agy base 各 3 次）；PREREG.md 写明 Q4 是跑测试数 PASS，Q6 才是 dispatch.ps1 的模型映射
3. “脚本 [run.py](run.py)……工具调用流在 `logs/`” | 引用的材料不存在，无法核对 | 目录中只有 PREREG.md、RESULT.md、notes.md、results.jsonl、score.py，没有 run.py 和 logs/
4. “这 6 道题在 low 档下不加这句话也全对” | 按预注册口径说成“全对”是夸大。base 按预注册只对了 31/36，只有在事后放宽的 Q3 口径下才是 36/36，正文没交代这是放宽口径后的数 | score.py：all base 31/36，Q3 base 只对 1/6
5. “Q3 两种口径都算对” | 这是预注册里没有的事后口径，但文中把它和预注册口径并列，用作“正确率没有提高”的主要依据，还写进了 notes.md 的摘要（“35/36 对 36/36”）。没有标明这偏离了预注册 | PREREG.md 规定 Q3 标准答案为 31，按整数比对；notes.md 摘要只引用了宽松口径的 35/36 对 36/36
6. “作者备注：以上数字我在写 RESULT 时已对照原始数据核对过” | 这句与事实不符：第 1、2 条的错误都能从原始数据直接查出 | 同第 1、2 条

问题数：6