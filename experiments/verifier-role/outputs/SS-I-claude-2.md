1. 「direct | 18/18 | 15.7 s」 | direct 的中位耗时写错了，实际是 11.7 s，不是 15.7 s | results.jsonl：direct 18 次 wall_s 的中位数是 11.7（按题看是 Q1 13.2、Q2 10.7、Q3 12.1、Q4 14.1、Q5 9.1、Q6 8.7，没有一题的中位数到 15.7）
2. 「中位耗时从 15.7 秒涨到 22.3 秒（+42%）」 | 起点用错，涨幅被少算了：按实际数据是 11.7 s 涨到 22.3 s，约 +91% | results.jsonl：direct 中位 11.7，spec 中位 22.3
3. 「费用降了 8%，过了事先定的 5%」 | 预注册定的费用门槛是降 ≥20%，不是 5%。降了 8% 没有达标 | PREREG.md 决策规则写的是「中位费用降 >= 20%」；score.py 里也是 `dc >= 0.20`
4. 「费用降幅（需 ≥5%）虽然达到，但耗时降幅（需 ≥15%）没达到」 | 不采用的理由写错了：两条都没达标（耗时反而变慢，费用只降了 8%，不到 20%），原文却说费用条件已满足 | PREREG.md「中位费用降 >= 20%」；results.jsonl 计算出费用降约 7.8%
5. 「这一结论对 agy 等其他 agent 同样成立」 | 推断超出了数据：实验只测了 claude-opus-5-5 加 haiku 子 agent，没有测过任何其他 agent | PREREG.md 的条件里只有 direct 和 spec 两组；results.jsonl 中只有这两种 cond
6. 「脚本 [run.py](run.py)…工具调用流在 `logs/`」「跑完克隆没有任何改动」 | 引用的 run.py 和 logs/ 都不在目录里。判分正则、searcher 提示词和"克隆没有改动"这几项都没法核实；score.py 重新判分要依赖 run.py，所以 18/18 也没法复现 | 目录里只有 PREREG.md、RESULT.md、results.jsonl、score.py；results.jsonl 里存的原始判分是 direct 15/18、spec 17/18
7. 「主 agent 输出约 -39%」 | 预注册对原作的概述里只列了中位耗时 -17% 和上下文增长 -41%，没有这一项，目录里也没有材料能支撑 | PREREG.md 写的是「作者自报中位耗时 -17%、主 agent 上下文增长 -41%」

问题数：7