1. "中位费用"表中 spec 行 "$0.0471" | 数字错了。spec 18 次的中位费用实际是 $0.0491 | results.jsonl：spec 的 cost 中位数为 0.049087
2. "费用只降了 11%" | 降幅算错了。实际只降了约 7.8%（1−0.0491/0.0532）；文中的 11% 是拿错误的 $0.0471 算出来的 | results.jsonl：direct 中位 0.05324，spec 中位 0.04909
3. "Q6 反而从 $0.015 涨到 $0.034" | spec 那头取的是单次 rep2 的值，不是中位数。spec Q6 三次是 0.0504、0.0343、0.0438，中位数是 $0.0438。前面的 $0.015 是中位数，两个数口径不一致 | results.jsonl：spec Q6 三次的 cost
4. 表中 "direct 18/18"、"spec 18/18" | 原始数据的判分是 direct 15/18、spec 17/18。18/18 是事后改了正则、用 run.py 重判出来的，但目录里没有 run.py，无法复核；表里也没标明这是改过之后的数字 | results.jsonl：direct Q5 三次都是 correct=false，spec Q5 rep1 是 false；目录里没有 run.py
5. "正则改成也接受 `57,0xx`……应算对" | 看过结果之后才改判分标准，预注册里没有这条规则。"57,0xx" 也比所说的 57,037 宽，会把 57,0 开头的其他数字都算对。改判的依据 leads.md 不在目录里，无法核实 | PREREG.md 规定的是"答案在仓库里唯一""按正则判分"，没说可以改；目录里没有 leads.md
6. "脚本 run.py……工具调用流在 `logs/`" | 文中引用的脚本和日志都不在目录里。score.py 要 import run.py 才能跑，所以文中的统计和重判都没法复现 | 目录里只有 PREREG.md、RESULT.md、results.jsonl、score.py
7. "主 agent 只收到几行摘要" | 上下文增长确实降了 57%，但 spec 主 agent 最后一次调用的输入 token 中位数反而比 direct 高。按"检索结果留在子 agent 那边"的说法推下去，读者会以为主 agent 的上下文整体更省，这是夸大 | results.jsonl：main_last_in 中位数 direct 11154，spec 11951.5
8. "Claude Code 内置的 Explore 子 agent 已经能做类似的委托……不需要再定义一个 searcher" | 本实验没测 Explore 子 agent，这个结论没有数据支撑 | results.jsonl 里只有 direct 和 spec 两个条件

问题数：8