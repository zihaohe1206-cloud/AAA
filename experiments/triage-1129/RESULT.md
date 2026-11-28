# 新流水线首日线索核实，与 skills.sh 降权（2026-11-29）

## 做法

用加了三个榜单来源的每日命令采到 `runs/2026-11-29/`（9 个分片，合并 93 条）。取 `merged.json` 里账本没见过的前 12 条，Codex（`-Web` low，124 秒）核实前 6 条、agy（low，80 秒）核实后 6 条：打开原作，记日期、许可证、可复现材料，打 0/1/2 分并给去向。提示词：[A](A.md)、[B](B.md)；结果：[codex-A](codex-A/triage.json)、[agy-B](agy-B/triage.json)。12 条用新加的 `knowledge.ps1 -AddJson` 跨进程记账，全部成功。

## 结果

| 采样来源 | 条数 | 得分 |
| --- | ---: | --- |
| Show HN / HN | 4 | 1、1、1、2（Turbotap、Ramgod、Herdr Space Groups、Agentic Signal） |
| GitHub Trending | 1 | 2（firecrawl，搁置待对照） |
| skills.sh Trending | 7 | 全部 0：云 API 推广（inference.sh、runcomfy、UX Pilot、Sleek）、蹭 obra/superpowers 名字的镜像包 |

这 7 条占了前 12 的一半以上，把讨论帖往后挤。上午的同源上限盲评（[记录](../source-cap/RESULT.md)）里 skills.sh 条目也是平均最低。

## 改动

`tools/merge-leads.ps1`：只在 skills.sh 趋势榜出现过的条目 Score 减 4；同一仓库若也被别的来源看到（例如同时上了 GitHub 趋势榜），不减。重新合并后，前 12 变成 4 条 Show HN、3 条 GitHub 趋势、5 条 Trendshift，skills.sh 条目全部退到后面。加了测试（刷量条目垫底、被其他来源看到的不受影响）；去掉减分时测试失败（变异测试，第一版夹具同分没抓到，已加强）。pwsh 7 与 5.1 都通过。

这改变了 11-27 盲评过的排序，但只作用于新来源的单一类别，HN 等原有来源的相对顺序不变。

## 后续

- 现在前 12 里 Trendshift 占 5 条，按 NEXT 原计划攒满 3 天分片后，用同样的核实或盲评看三个榜单来源的得分，再定要不要继续调整。
- skills.sh 的价值留在「知道某个技能正在被大量安装」：去重后它仍在 `merged.json` 后段，需要时可查。

撤回：删掉 merge-leads.ps1 里的 `$installOnly` 三行和对应测试。
