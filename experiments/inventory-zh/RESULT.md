# 中文检索本机能力

2026-11-27，对应 NEXT 队列“复查本地检索”：中文单独查询会漏掉只写了英文描述的能力。

## 做法

1. 我先写中文到英文的通用对照表，共 66 个词，提交锁定在 `caa385c`，之后才看测试题。这张表已弃用，存为 [synonyms-rejected.json](synonyms-rejected.json)。
2. Codex（low 档）看着能力清单快照，没看对照表，出 12 道题：中文任务、中文关键词、标准答案。至少一半答案的描述里没有中文（[TASK.md](TASK.md)，[queries.json](queries.json)）。
3. 另开一个 Codex 会话，看不到清单，只给 12 句任务和 AGENTS 规则（“-Query 关键词,英文同义词”），让它自己写检索词（[terms-agent.json](terms-agent.json)）。
4. 同一个 `inventory.ps1`，比较几种查询方式的召回率和带出的条数（清单共 73 项）。

## 结果

| 查询方式 | 召回 | 12 题共带出 |
| --- | --- | --- |
| 纯中文关键词（旧版） | 0/12 | 0 |
| 纯中文加对照表 | 5/12 | 63 |
| agent 自己写的中英文词 | 9/12 | 31 |
| agent 的词加对照表 | 12/12 | 150 |
| agent 的词，拆短语后去词尾 | 11–12/12 | 90–170 |
| agent 的词，整词去词尾（采用） | **10/12** | 37 |

- 去词尾解决的是子串匹配不对称：查 “transcription” 匹配不到描述里的 “transcript”。
- 仍漏的 2 条是 `check-docs` 和 `merge-leads`，它们的描述里没有 “broken links”“dedup” 这类词。只为这组题去改描述等于对着答案调参，没有做。

## 结论

- **AGENTS 规则的作用**：“带英文同义词”这条是必要的，纯中文查询一题都找不到。现在只要查询里全是非英文词，`inventory.ps1` 就会提示补英文词。
- **采用**：整词去词尾，默认开启，`-NoStem` 关闭。脚本保持纯 ASCII，在 5.1 和 7 下都验证过。
- **不采用**：固定的中文对照表。它补全召回的代价是 5 倍噪声，覆盖也有限，“去重”“批注”“滑块”这类领域词它管不到。agent 自己翻译效果更好。
- **局限**：只有 12 道题，题目出自 Codex，检索词也出自 Codex，只有一家。

## 第二轮（2026-12-04）：补检索词

NEXT 第 11 条说过，下次改 `check-docs`、`merge-leads` 时顺手补常用检索词。动手前先测一遍，避免对着答案调参。

- 我写了 8 道新题（[tasks.json](round2/tasks.json)），其中 4 道对应这两个脚本，另外 4 道对应额度、视频、心跳、上游发布，作对照。agy 看不到能力清单，只按 AGENTS 规则写检索词（[terms.json](round2/terms.json)）。计分：`pwsh experiments/inventory-zh/round2/measure.ps1 [-Terms 文件]`。
- agy 写的是 doc、check、merge、dedup 这类短词，现有描述下 8/8 全部命中，共带出 81 行，主要靠脚本名命中。
- 第一轮 Codex 写的是长短语（[terms-round1-codex.json](round2/terms-round1-codex.json)），用在同样 4 道题上：`check-docs` 0/2，`merge-leads` 2/2（“dedup” 本来就是 “deduplicate” 的子串）。
- 改动：只在 `check-docs.ps1` 的头部注释里补了 “broken links, link checker”。改完 Codex 长短语也 2/2 命中，每题只带出 1 行；agy 短词仍是 8/8、81 行。`merge-leads` 改前就能命中，没改。
- 另外，前一版测量脚本把参数 `[string] $Terms` 和变量 `$terms` 混用了。PowerShell 变量名不分大小写，JSON 数组被悄悄转成字符串，第一次测出 0/8。写 PowerShell 时，参数名和局部变量名不要只差大小写。
