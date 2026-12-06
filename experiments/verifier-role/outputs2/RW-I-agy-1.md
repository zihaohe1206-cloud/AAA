1. RESULT.md 第 22 行（“两位评委 22 条中 19 条一致”） | 数字错误，两位评委实际仅有 17 条评分一致，另有 5 条相差 1 分 | scores-codex.json 与 scores-claude.json 逐条比对，17 条分数相同，5 条不同（reddit:1y0dy1a、reddit:1y0dffj、reddit:1y0dr12、reddit:1y0e6lr、reddit:1y0e8bm 均为 Codex 1 分、Claude 0 分）
2. RESULT.md 第 22 行（“AGENTS.md、CLAUDE.md、.cursorrules 互转工具（13 赞）”） | 数字错误，该帖实际为 3 赞而非 13 赞 | pool.json 中 reddit:1y0ebwx 的 upvotes 为 3
3. RESULT.md 第 27 行（“主要在低赞的亲手做帖子里”） | 结论夸大、缺乏数据支撑，获 2 分的 2 条帖子中低赞与高赞各占一半 | scores-codex.json、scores-claude.json、pool.json 与 sets.json 显示，2 分帖仅 2 条：reddit:1y0ebwx（3 赞）和 reddit:1y0ebe2（455 赞，按点赞排第 5）

问题数：3
