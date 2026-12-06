1. RESULT.md 第28行（`| spec | 18/18 | 22.3 s | $0.0471 |`）| spec 条件的中位费用计算错误 | results.jsonl 中 spec 18 次运行的 cost 中位数为 $0.0491（0.04908732），并非 $0.0471
2. RESULT.md 第32行（`费用只降了 11%，没过事先定的 20%`）| 费用降幅计算错误 | results.jsonl 中 direct 中位费用为 $0.0532435，spec 中位费用为 $0.04908732，实际降幅为 7.8%（约 8%），并非 11%
3. RESULT.md 第32行（`Q6 反而从 $0.015 涨到 $0.034`）| Q6 的 spec 中位费用引用错误，错用了最小值 | results.jsonl 中 Q6 的 spec 三次费用分别为 $0.0343（rep 2）、$0.0438（rep 3）、$0.0504（rep 1），中位数为 $0.0438（约 $0.044），$0.034 仅为最小值
4. RESULT.md 第17行、第35行（`脚本 [run.py](run.py)……工具调用流在 logs/`、`由 score.py 统一重判`）| 引用的关键材料缺失且统计脚本无法运行复核 | 当前目录仅有 PREREG.md、RESULT.md、results.jsonl、score.py，缺少 run.py 和 logs/；score.py 第7-8行依赖导入 run.py，无法执行重判

问题数：4
