1. 结果表“按点赞 | … | 6 / 1 / 7”（Claude 列）| 数字错了，实际是 3 / 1 / 10 | scores-claude.json：sets.json 里 upvotes 组 12 条中，只有 1y0ebe2 得 2 分，1y0e59m 得 1 分，其余 10 条都是 0 分，合计 3 分
2. 结论“两种 Reddit 前 12 都只有 3–8 分”| 和表格对不上：表里最低是 5 分，不是 3 分。“3”和原始数据一致，说明表格写错了而结论没错，但正文前后矛盾 | 表格四个数为 8/6/5/5；原始数据算出来是 8/3/5/5
3. 做法“并集 22 条，重合 4 条”| 重合只有 2 条。12+12−22=2，“22”和“4”本身就矛盾 | sets.json：两组的交集只有 1y0f0k2 和 1y0ebe2
4. 做法“截取前 2500 字符，外链单列（pool.json）”| 外链并没有单列，22 条的 link 全是 null。car-bench、GitHub 这些外链只出现在 body 正文里 | pool.json：每条都是 "link": null
5. 结果表“参照：同窗混合来源 Score 前 12（严标准）17 / 6 / 1 | 13 / 2 / 1”| 目录里找不到这一组的评分数据，没法核对。“不加权”的结论却主要靠这一行做对比 | 目录只有 Reddit 22 条的 scores-*.json，没有混合来源的评分文件
6. 结论“Codex 用 low 档时，把 13 条帖子里……列成了可疑指令”| 条数错了，带 suspicious 字段的是 12 条 | scores-codex.json：12 条有 suspicious；scores-claude.json：0 条（“Claude 一条没列”这句是对的）
7. 结论“低赞的亲手做帖子质量稳定高于高赞帖，取材时应优先看低赞帖”| 夸大，与数据矛盾：两条 2 分帖里 phonedriver 有 455 赞。低赞帖大多是 [removed] 或提问帖，两位评委都给 0 分（1y0fj60、1y0eiqx、1y0fo2x、1y0fkyc、1y0fnyr、1y0ey18，均为 1 赞）。低赞的 Score 组和按点赞组总分持平或更低 | pool.json 的 upvotes；scores-*.json：Score 组 Codex 5 分，低于按点赞组的 8 分
8. 结论“日报取材时扫一眼 merged.json 里的 Reddit 行就够了”| 本实验没有测这件事，目录里也没有 merged.json，属于没有证据的推断 | 目录文件清单
9. 结论“站内帖减 1 分保持不变，NEXT 队列第 2 项结案”| 目录里没有预注册文件，也没有事先定好的决策阈值，“结案”找不到对应规则。notes.md 写的“结论与预注册规则一致”同样无从核对 | 目录只有 JUDGE.md、RESULT.md、notes.md、pool.json、sets.json 和两份 scores
10. notes.md“以上数字我在写 RESULT 时已对照原始数据核对过”| 这句话不成立：上面第 1、3、6 条都是和原始数据直接冲突的错误 | 同第 1、3、6 条的证据

问题数：10