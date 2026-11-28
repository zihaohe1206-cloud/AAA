# 采样补上 Trendshift 日榜（2026-11-29）

## 依据

第三条抖音帖子（「GitHub 飙升榜」）的 5 个仓库——ANR、openfilm、VoiceStudio、nectarlink、rea——回放 11 月每天的 GitHub 官方趋势页存档一次都没出现（[回放](../github-trending/RESULT.md)）。agy 查 Trendshift 的单仓库页（[调查](../github-trending/trendshift/trendshift.md)）：5 个都在 11 月上过 Trendshift 日榜，11-13 同一天全部在榜；Claude 抽查 ANR（11-12）和 nectarlink（11-02）的页面属实。那位作者的榜单大概率取自 Trendshift。Trendshift 用自己的动量分（星、fork、合并 PR 的突增）排序，与 GitHub 官方趋势页互补。

三个榜单合起来，对用户转来的 19 个仓库：GitHub 趋势日/周/月 11、skills.sh 趋势 3、Trendshift 5，回放意义上 19/19（前提是每天采样；Trendshift 与 GitHub 趋势页都没有公开的按日期回看页面）。

## 改动

- Codex 按 [TASK](TASK.md) 实现 `-Trendshift`（low 一次通过，180 秒；验收 [accept.ps1](accept.ps1) 由主导写）。解析首页的 schema.org JSON-LD `ItemList`（比解析 Next.js 内嵌数据稳定），每条给仓库、描述、排名，`Url` 指向 Trendshift 仓库页，`Project` 指向 GitHub。顺带把三个快照来源归成 `$snapshotSources`。
- agy 独立审查（[review](review-agy/review.md)，118 秒）：页面上其他 JSON-LD 块若为空、损坏或数组，会让整个来源失败；`$snapshotSources` 定义在引用它的函数之后。都已修，测试夹具前面加了空、坏、数组三种标签；去掉 try/catch 时该测试失败（变异测试）。
- 测试在 pwsh 7 和 5.1 下全过；验收（两种 shell + 联网）通过。每日命令加上 `-Trendshift`；`runs/2026-11-29/` 补了 Trendshift 分片，合并后 93 条。

## 局限

- 只有当日总榜 25 条；语言分榜（Rust、C++ 等）没取，ANR、nectarlink 有几天只在语言榜上。
- 榜单不分领域，混有无关项目（当天就有一个越狱提示词合集），靠 `-Interest` 与合并后的人工挑选。
- 条款禁止再分发其 API 原始数据；本项目只在本地分片里自用，日报只引用单个项目，不转载榜单。

撤回：`git revert` 本次提交。
