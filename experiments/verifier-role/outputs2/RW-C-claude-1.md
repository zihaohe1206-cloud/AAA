1. 位置：“两位评委 22 条中 19 条一致” | 数错了，实际只有 17 条一致，5 条分数不同（都是 1 对 0） | scores-codex.json 和 scores-claude.json 逐条比对：1y0dy1a、1y0dffj、1y0dr12、1y0e6lr、1y0e8bm 这 5 条 Codex 给 1、Claude 给 0；notes.md 里的“19 条”也是错的
2. 位置：“AGENTS.md、CLAUDE.md、.cursorrules 互转工具（13 赞）” | 赞数错了，实际是 3 赞 | pool.json 中 reddit:1y0ebwx 的 upvotes=3；notes.md 里“只有 13 赞”也错了
3. 位置：“主要在低赞的亲手做帖子里” | 夸大了。两位都给 2 分的只有 2 条，其中 phonedriver 有 455 赞，在按点赞排的前 12 里，样本也撑不起“主要”这个说法 | pool.json：1y0ebe2 upvotes=455，1y0ebwx upvotes=3；sets.json 中 1y0ebe2 同时出现在 upvotes 组和 score 组
4. 位置：“合并表里有两个不同帖子标题相同……按 id 去重留下了两条” | 说法不准。这两条不只是标题相同，正文也完全一样，属于重复帖没被去重，不是“不同帖子”碰巧同名 | pool.json 中 1y0f0k2 和 1y0ey18 的 body 相同；scores-claude.json 对 1y0f0k2 的 reason 写的是“与 1y0ey18 内容相同的提问帖”
5. 位置：“普通的‘欢迎反馈’‘捐款链接’也列成了可疑指令” | 把 Codex 的标注一概说成噪声，有点淡化了。捐款那条是在正文里反复贴捐款链接、带“BODY (copy this)”字样的募捐帖，Claude 也因为“主要目的是募捐”给了 0 分。把它跟“欢迎反馈”一样算作“普通”内容，不太对 | scores-codex.json 中 1y0ebx7 的 suspicious 字段；scores-claude.json 中 1y0ebx7 的 reason
6. 位置：“参照：同窗混合来源 Score 前 12（严标准）17 / 6 / 1、13 / 2 / 1”和“共 84 条” | 结论的主要对比依据是这组参照数字，但目录里没有对应的评分文件或候选清单，没法核对 | 目录里只有 pool.json、sets.json 和两份 scores，都只覆盖这 22 条 Reddit 帖
7. 位置：notes.md“以上数字我在写 RESULT 时已对照原始数据核对过” | 这句话不成立，第 1、2 条的错误在 notes.md 里也有，而且和原始数据对不上 | 同第 1、2 条

问题数：7