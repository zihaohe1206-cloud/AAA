1. 「两位评委 22 条中 19 条一致」| 一致的条数算错了，实际只有 17 条。有 5 条两位评委给分不同：1y0dy1a、1y0dffj、1y0dr12、1y0e6lr、1y0e8bm，都是 Claude 给 0 分、Codex 给 1 分 | scores-claude.json 与 scores-codex.json 逐条比对：22 条中 17 条同分
2. 「AGENTS.md、CLAUDE.md、.cursorrules 互转工具（13 赞）」| 点赞数写错了，应为 3 赞 | pool.json 中 reddit:1y0ebwx 的 "upvotes": 3
3. 「参照：同窗混合来源 Score 前 12（严标准）| 17 / 6 / 1 | 13 / 2 / 1」| 目录里找不到这组参照的条目和评分，没法核对。结论「远低于混合来源 Score 前 12 的 13–17 分」以及「不加权」的决定都靠这一行，等于没有证据支撑 | 目录里只有 pool.json、sets.json 和两份 scores 文件，22 条全部是 Reddit 帖，没有混合来源的数据
4. 「偶尔能找到一条好线索，主要在低赞的亲手做帖子里」| 结论夸大了，也和自己的数据矛盾。全部只有 2 条拿到两位评委的 2 分，其中 phonedriver 有 455 赞，在点赞前 12 里，不算低赞。只凭剩下 1 条低赞帖说不出「主要在低赞」 | pool.json 中 reddit:1y0ebe2 的 upvotes 为 455；sets.json 的 upvotes 组包含它；两份 scores 里 2 分只有 1y0ebe2 和 1y0ebwx
问题数：4