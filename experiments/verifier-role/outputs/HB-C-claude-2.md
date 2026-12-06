1. "Show HN（单源对照）| 12 | **0.67** / 4 / 2 / 6"（agy 一栏）| agy 的分布写错了。实际是 3 条 2 分、2 条 1 分、7 条 0 分。按 4/2/6 算，均分应为 0.83，和同一格里写的 0.67 对不上 | triage-agy.json 对照 key.json：Show HN 中 2 分的只有 B12、B13、B29，1 分的是 B18、B20，B25 给的是 0 分。(3×2+2)/12=0.67

2. "将 `-HNBroadMinPoints` 默认值从 `5` 调整为 `15`" | 改动和文中分析相矛盾。分析显示 `points >= 10` 能 100% 保留 ≥1 分的条目，而 ≥15 会误杀 3/4 条 ≥1 分条目，连唯一的 2 分条 B31 也会被去掉。最后却选了 15。"削减近一半"的 72/159 也是按 <10 算的，不是按 15 | RESULT.md 自己的分层段落；notes.md 也写"`points >= 10` 保留全部 4/4"；key.json 标题里 B10[12]、B22[12]、B31[11] 都低于 15

3. "说明 low 档单家评委已足够可靠，今后此类复评只派一家即可" | 推断过头。样本只有 36 条，其中 26 条两家都给 0 分，这部分本来就容易一致，撑高了一致率。唯一一条分歧（B25）正好落在有价值的对照组。只凭一次实验就决定今后改流程，证据不够 | triage-agy.json 和 triage-claude.json：只有 B25 不同（0 对 1），其余两家都是 0 分的有 26 条

4. "HN Broad 按 `points` 阈值分层（24 条样本）" | 分层用的 points 在原始数据里没有。key.json 里所有条目 points 都是 0，只能从标题方括号里的数字倒推。score.py 预设的分层是 <30 / ≥30，build.py 统计的是 ≥30 / ≥50。10/15 这两个阈值是看过结果后另定的，脚本没有输出过，等于事后选阈值 | key.json：points 全为 0；score.py 的分层只有 30；build.py 只打印 ≥30、≥50

5. "`points < 10` 共 **72/159（45.3%）**" | 目录里没有任何材料支持这个数。build.py 只统计 ≥30 和 ≥50，全量池子的数据也不在目录里 | build.py 的 print 语句；目录里没有 merged.json 或 discover-hn-broad.json

6. "来源隐去、顺序打乱（[key.json](key.json)、[prompt.md](prompt.md)）" | 引用的 prompt.md 不在目录里。任务说明里提到的预注册文件也找不到，所以 notes.md 那句"结论与预注册规则一致"没法核实 | 目录里只有 RESULT.md、build.py、key.json、notes.md、score.py 和两份 triage JSON

问题数：6