# 采样补上 GitHub 趋势榜（2026-11-29）

## 问题

用户转来的三条抖音帖子共列出 19 个仓库（[原文](../douyin-hotlist/SOURCES.md)）。查本项目的采样分片和账本：今天之前只知道其中 3 个（claude-mem、hyperframes、vercel-labs/skills），而且都不是采样脚本发现的。现有六个来源（Show HN、HN、HF Daily Papers、V2EX、Reddit、YouTube）都按讨论帖采样，覆盖不到「在 GitHub 上涨星快、但没人发帖讨论」的项目。

## 同一份 19 个仓库，各来源当天的召回

| 来源 | 条数 | 召回 | 备注 |
| --- | ---: | ---: | --- |
| 现有采样（11-27、11-28 两天分片） | — | 0/19 | 只留了两天分片 |
| GitHub 趋势页 日榜 | 16 | 0/19 | |
| GitHub 趋势页 周榜 | 15 | 1/19 | plannotator |
| GitHub 趋势页 月榜 | 18 | 10/19 | 第一条帖子（「GitHub 11月热榜」）的 8 个全中，另有 agent-browser、hyperframes |
| OSS Insight 趋势 API | 0 | — | 官方标注自 2026-03 起数据不可用 |
| Trendshift 首页 | 25 | 未计 | 只有当日快照，无列表接口 |
| skills.sh `/trending` | 600 | 未计 | 页面内嵌 `initialSkills` JSON，可作技能榜候选（[agy 调研](skills-sh/skills-sh.md)） |

第三条帖子的项目（ANR、openfilm、VoiceStudio、nectarlink、rea）是更早某周的飙升榜，今天的快照已经看不到。快照类来源只有每天采样、存分片，才能积累出历史。

## 改动

`tools/discover.ps1` 加 `-GitHubTrending`（`-GitHubTrendingSince` 可选期），写 `discover-github-trending.json`。Codex 按 [TASK](TASK.md) 实现，验收脚本 [accept.ps1](accept.ps1) 由主导写（两种 shell 下跑测试 + 联网冒烟），low 档一次通过（102 秒）。之后：

- Claude 把排序从「本期新增星数」改为「本期新增星数 / 期天数」，否则月榜的大数字会在 `-Limit` 截断时挤掉当天才冒头的项目；
- agy 独立审查（[review](review-agy/review.md)）指出去重仍按原始星数、与排序口径不一致（一个同时上日榜和月榜的项目会被月榜那条覆盖、排名下降），测试也没测到跨期排序；另有空期数会静默写空分片、单数 `1 star today` 解析不到。都已修，并加了跨期用例；把去重改回旧逻辑时该用例失败（变异测试），确认它真能区分。
- 每日采样命令（AGENTS 第 3 步、NEXT 队列第 1 项）加上 `-GitHubTrending`。

实跑（带 `-Interest agent,skill,claude,codex,mcp,llm`）取 24 条，既有 t3code、security-audit-skill、hallmark 这类月榜项目，也有 obra/superpowers、HKUDS/CLI-Anything、minimind 等当日新上榜的；还冒出几条账本里没有的线索（pbakaus/impeccable、yetone/magpie、alibaba/open-code-review），留给下次日报。

## 局限

- 解析依赖 GitHub 趋势页现在的 HTML 结构和英文星数标签；改版会让来源报「No repository rows parsed」并告警，不影响其他来源。
- 补跑旧窗口拿到的是当前快照，条目时间被约束进窗口，不代表当时真的在榜。
- 趋势榜不分领域，靠 `-Interest` 的 2/3 名额挑相关项，其余 1/3 按日均星数取，会混进非 AI 项目（如 sherlock）。
- Codex 沙箱里的 5.1 直连 GitHub 失败（「基础连接已经关闭」），联网验收只在主导环境跑过。

撤回：`git revert` 本次提交。

## 补充：用 11 月的存档回放「每天采样」（同日）

Wayback Machine 有 11 月每天一份的 GitHub 日榜存档（28 份）和 8 份周榜，取到 35/36 份（11-21 日榜取不到），用同样的解析回放：

| | 召回 |
| --- | ---: |
| 11 月每天采一次日榜 + 周榜（存档回放） | 10/19 |
| 再并上 11-29 当天的月榜 | 11/19 |
| 再加 skills.sh 趋势榜覆盖的 3 个纯技能（find-skills ← vercel-labs/skills；design-mobile-apps，榜上来源是镜像 designed-by-ai/skills 而非 sleekdotdesign；reddit-automation ← flowkit-labs/skills） | 14/19 |

首次上榜日期：t3code、OpenMausBot、claude-mem、mattpocock/skills 11-01 日榜；hallmark 11-01 周榜；hyperframes 11-03 周榜；agent-browser 11-06；security-audit-skill 11-07；anthropics/skills 11-08；plannotator 11-14。也就是说，这些项目在抖音帖子发出前一到四周就上过榜，每天采样会更早看到。

第三条帖子的 5 个（ANR、openfilm、VoiceStudio、nectarlink、rea）在 11 月任何一份日榜、周榜存档里都没出现（存档每天一份，可能漏掉当天短暂上榜的）。那位作者的「飙升榜」另有来源，GitHub 趋势页覆盖不到，留作开放问题：rea 的 README 挂了 Trendshift 徽章，下次可以查 Trendshift 的单仓库历史排名。
