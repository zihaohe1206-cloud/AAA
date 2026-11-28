# 按 writing-for-agents 改写 AGENTS.md：不采用（2026-11-29）

来源：mattpocock/skills 的 [writing-for-agents](https://github.com/mattpocock/skills/tree/bbadaa631c37af594e5a05c9cefacd9956136b18/skills/productivity/writing-for-agents)（agy 通读该仓库 39 个技能后排第一的候选，[调研](../douyin-hotlist/skill-survey/skill-survey.md)）。主张：常驻文件按信息层级下沉、每步写完成条件、禁令改正面表述、删无效句。

## 做法

1. 无头 Claude（medium，167 秒）按技能改写 [AGENTS.v1.md](AGENTS.v1.md) 为 [AGENTS.v2.md](AGENTS.v2.md)，硬约束：规则、边界、带日期的决定一条不丢；只有目标文件已完整写有该内容才能下沉；安全边界留在正文。它同时交了逐条映射 [RULES-MAP.md](RULES-MAP.md)。[任务](TASK-rewrite.md)
2. Codex（low，43 秒）按本项目「改了 / 丢了 / 加了」模板逐条核对：[fact.json](fact/fact.json)。
3. 交接测验：12 道只考 AGENTS 规则细节的新题 [QUIZ.md](QUIZ.md)，答案键在答题期间放在仓库外。Codex、agy 各开全新会话（low），每份只给一个版本，共 4 份答卷。

## 结果

| | v1 | v2 |
| --- | --- | --- |
| 字数（去空白） / 行数 | 6129 / 64 | 6388 / 99 |
| 测验 Codex | 24/24 | 24/24 |
| 测验 agy | 24/24 | 24/24 |

核对：v2 改了 8 处意思、丢 1 处、新增 3 条硬性条件。改意思的多是语气：「可以复测旧结论」变「复测旧结论」，「可用内容比较结束重复试验」变「用内容比较结束」，「优先从前 12 条取材」变「按原序取前 12 条」；还有一句「只依赖公共安装」和保留的「项目库依赖用清单和锁文件在项目目录还原」相互冲突。丢的是「推荐的新网站记账后去看」里的「去看」。新增的是每步的「完成」条件被写成进入下一步的硬门槛。

## 结论

- 不采用。v1、v2 在测验上都满分，没有可测的理解收益；改写反而改了 8 处意思、变长了 4%。这和 11-27 的发现一致：agent 改写会悄悄改语气（[记录](../pstack-writing/RESULT.md)），这次连「可以」与「必须」都换了。
- 硬约束下几乎没有内容能下沉（DEPENDENCIES 写明安装规则以 AGENTS 为准，METHOD 本身就是 AGENTS 的指针目标），所以技能最主要的「减负」手段在这份文件上用不上。
- 可取的一点留作以后单独试：给每日步骤写可核对的完成条件。要做就只加这一项，用会失败的场景测（例如故意少记一条账，看接手的 agent 会不会停下），而不是整篇改写。
- 局限：测验到天花板，区分不出细微差别；只测了 low 档两家；判分人是出题人。
