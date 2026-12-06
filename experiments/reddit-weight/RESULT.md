# 要不要给 Reddit 帖加权

2026-11-27。起因：第二窗口里 `merge-leads.ps1` 的 Score 前 12 一条 Reddit 帖都没有，因为站内帖按讨论页减 1 分（[rank-signal](../rank-signal/RESULT.md)）。问题是 Reddit 里有没有足够多的好线索，值得为它加权。

## 做法

- **候选**：第二窗口（UTC 11-12 至 11-19）的 Reddit 分片，共 84 条，覆盖 r/ClaudeAI、ClaudeCode、LocalLLaMA、ChatGPTCoding。
- **两组前 12**（[sets.json](sets.json)），并集 22 条，重合 2 条：
  - 按点赞排；
  - 只在 Reddit 帖子里按 merge-leads 的 Score 排。
- **正文**：Reddit 页面评委通常打不开，所以从 Arctic Shift 的 `posts/ids` 接口取帖子正文，截取前 2500 字符，外链单列（[pool.json](pool.json)）。
- **盲评**：严标准（[JUDGE.md](JUDGE.md)，相关性写死）。两位评委：Codex 用 low 档并联网，Claude 用 WebFetch。

## 结果

| Reddit 前 12 | Codex 总分 / 2 分 / 0 分 | Claude 总分 / 2 分 / 0 分 |
| --- | --- | --- |
| 按点赞 | 8 / 1 / 5 | 3 / 1 / 10 |
| Reddit 内按 Score | 5 / 2 / 9 | 5 / 2 / 9 |
| 参照：同窗混合来源 Score 前 12（严标准） | 17 / 6 / 1 | 13 / 2 / 1 |

两位评委 22 条中 17 条一致，没有意见相反的。两位都给 2 分的只有 2 条：AGENTS.md、CLAUDE.md、.cursorrules 互转工具（3 赞），以及 phonedriver，让 Claude 操作手机（455 赞）。按点赞排的前几名是上市新闻、求助帖和夸赞帖。

## 结论

- **不加权**：两种 Reddit 前 12 都只有 3–8 分，远低于混合来源 Score 前 12 的 13–17 分。站内帖减 1 分保持不变，NEXT 队列第 2 项结案。
- **Reddit 的价值**：偶尔能找到一条好线索，主要在低赞的亲手做帖子里。日报取材时扫一眼 `merged.json` 里的 Reddit 行就够了。
- **两个小问题**：
  - 合并表里有两个不同帖子标题相同，都是 “Why is claude so bad at model creation…”，按 id 去重留下了两条。
  - Codex 用 low 档时，把 12 条帖子里（原写 13 条，2026-12-07 按 scores-codex.json 更正）普通的“欢迎反馈”“捐款链接”也列成了可疑指令，Claude 一条没列。可疑字段在 Codex low 档下噪声多，以后看结果时以内容为准，不必逐条追查。
- **局限**：只测了一个窗口和 4 个子版块；正文截取丢了长帖后半段；评委没看评论区。
