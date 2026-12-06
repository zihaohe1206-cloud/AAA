我只依据目录里的四个文件核对：PREREG.md、RESULT.md、results.jsonl、score.py。results.jsonl 共 36 条，rc 全为 0。我用自己写的 Python 单行命令（只读）从 results.jsonl 重算了统计，score.py 依赖 run.py，没法运行。

1. 结果表 "direct | 18/18 | 15.7 s" | direct 的中位耗时算错了，实际是 11.7 s。 | results.jsonl：direct 18 次 wall_s 的中位数是 11.7。
2. "中位耗时从 15.7 秒涨到 22.3 秒（+42%）" | 因为基线算错，涨幅被少报了将近一半。实际是 11.7→22.3 s，涨了约 91%。 | results.jsonl：spec 中位 22.3 ÷ direct 中位 11.7 ≈ 1.91。
3. "费用降了 8%，过了事先定的 5%" | 引用的门槛和预注册不符。预注册写的是费用降幅 ≥20%，从来没有 5% 这个门槛。 | PREREG.md："中位费用降 >= 20%"；score.py 里也是 `dc >= 0.20`。
4. "费用降幅（需 ≥5%）虽然达到，但耗时降幅（需 ≥15%）没达到" | 写错了门槛，还说费用条件"达到"。实际 8% 远低于 20%，两个条件都没满足。另外耗时不是"没降够"，而是变慢了 91%。不采用的结论没错，但给出的理由不对。 | PREREG.md 决策规则；results.jsonl：中位费用 0.0532→0.0491，降了 7.8%。
5. "spec | 18/18"、"direct | 18/18" | 原始数据里的正确数是 direct 15/18、spec 17/18。18/18 是改了判分正则之后重判的结果，但改正则的 run.py 不在目录里，没法核实。这次改动发生在看过结果之后，预注册里也没写，正文却没把它当作偏离预注册来说明。 | results.jsonl 的 correct 字段：direct 的 Q5 三次都是 false，spec 的 Q5 rep1 是 false；目录里没有 run.py。
6. "脚本 run.py……工具调用流在 logs/" | 文中引用的 run.py 和 logs/ 都不在目录里，score.py 运行不了，这部分无法复现。 | 目录里只有 PREREG.md、RESULT.md、results.jsonl、score.py；score.py 需要加载 run.py。
7. "这一结论对 agy 等其他 agent 同样成立" | 结论被推广到了没测过的 agent，属于夸大。实验只测了 claude-opus-5-5 主 agent 加 haiku 子 agent。 | PREREG.md 条件；results.jsonl 只有 direct 和 spec 两种条件。

问题数：7