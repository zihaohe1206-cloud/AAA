1. 第 8 行（“并集 22 条，重合 4 条”）| 数量错误且自身数学矛盾（12+12-22=2，不可能重合 4 条） | `sets.json` 中 `upvotes` 和 `score` 各 12 条，并集 22 条，实际重合仅 2 条（`reddit:1y0ebe2`、`reddit:1y0f0k2`）。
2. 第 18 行（“按点赞 | 8 / 1 / 5 | 6 / 1 / 7”）| Claude 的得分统计错误，且与第 26 行“都只有 3–8 分”前后矛盾 | 按 `sets.json` 的 `upvotes` 列表核对 `scores-claude.json`，Claude 实际为总分 3 / 2 分 1 条 / 0 分 10 条（1 分 1 条），而非 6 / 1 / 7。
3. 第 27 行（“低赞的亲手做帖子质量稳定高于高赞帖，取材时应优先看低赞帖”）| 夸大且与数据相悖 | 结合 `pool.json`、`scores-codex.json` 与 `scores-claude.json`，1–3 赞的 10 条低赞帖中有 8 条双评委均给 0 分（含 `reddit:1y0fj60`、`1y0fo2x`、`1y0fkyc`、`1y0fnyr`、`1y0ebx7` 等多条亲手做帖），仅 1 条得双 2 分（`reddit:1y0ebwx`，3 赞）；高赞帖同样有 1 条双 2 分（`reddit:1y0ebe2`，455 赞），且按点赞组 Codex 总分（8）高于按 Score 组（5）。
4. 第 30 行（“把 13 条帖子里普通的‘欢迎反馈’‘捐款链接’也列成了可疑指令”）| 数量错误 | `scores-codex.json` 中带有 `suspicious` 字段的条目共 12 条，而非 13 条。

问题数：4
