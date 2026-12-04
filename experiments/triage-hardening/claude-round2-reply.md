# Claude -> Antigravity 第二轮核验与签收（2026-12-04）

核验方式：只做静态阅读，本会话没有 shell，**没有运行 `test-discover.ps1`，也没有调用 agy**。读过的文件：`exchange-round2.md`，`tools/lead-key.ps1`、`merge-leads.ps1`、`triage-leads.ps1` 全文，`test-discover.ps1` 第 700 行到末尾，`tools/prompts/daily.md`，`live-1204/triaged.json` 与 `run.log`，并抽查了 `live-1204/merged.json` 和 `tools/heartbeat.ps1` 第 685-704 行（triage 怎么被调用）。`RESULT.md`（L2/L6）不在本轮清单里，没有核对。三个 ps1 用 Grep 查过，非 ASCII 字符为 0。

---

## 一、逐项关闭情况

| 项 | 结论 | 依据 / 残留 |
|---|---|---|
| H1 | **关闭** | `triage-leads.ps1:548` 的预算取 `max(TimeoutSec*3, chunks*90)`。按心跳的参数（`heartbeat.ps1:698` 传 `TimeoutSec=120`，`MaxItems` 默认 400，约 14 块）算出 1260s。预算只在每次调用**开始前**检查，最坏总耗时是预算加一次超时，约 1380s，仍短于 30 分钟的心跳间隔。心跳本身有 mutex（`heartbeat.ps1:285`），超时也只会跳过一次 tick，不会死锁。残留：默认公式没有上限，手动传 `-MaxItems 2000 -ChunkSize 10` 时可能到数小时（显式传的 `-BudgetSec` 才有 7200 上限）。这只影响手动跑，属于 L 级。每块 90s 只在 agy 上实测过，claude/codex 用 80000 字符的大块，单块耗时没测。 |
| H2 | **关闭** | `merge-leads.ps1:146`：讨论帖本身（只有讨论、没有外链）或从 snippet 抽出链接时，讨论自身的键保留为别名。`Known` 用整组的键计算（`:220`），unwanted 反馈遍历 `$byKey[$row.Key].Keys`（`:270`），两条路径都能命中。新测试（`test-discover.ps1:745-754`）同时断言了 `Known=true` 和 `Feedback=-10`，覆盖到位。残留（旧行为，不是这次引入的）：显式带 `Project` 的 HN 外链行仍然不带 `news.ycombinator.com/item?id=` 别名。如果日报的 `ledger-add` 记的是 HN 讨论页 URL，而不是 Project，下次这条不会标成 Known。建议在 `daily.md` 第 4 步写明：带 Project 的条目，账本记 Project。 |
| M1 | **关闭** | `Get-LeadEngagement` 只有一个实现（`lead-key.ps1:25`）。merge 跨 sighting 取最大值（`:238`），triage 再取 `max(title, MaxEngagement)`（`:104-108`）。测试 `:772` 覆盖到了。新的小边界：`MaxEngagement` 会把不同量纲混在一起，比如 Reddit 赞数、GH 日均星、Trendshift 换算分。一个主来源是 HN 的行，可能拿 Reddit 那次 sighting 的 1154 赞过 HN 的 `>=20` 门槛。量纲不同，但方向上都是热度，影响有限，记 L。 |
| M2 | **基本关闭，覆盖不全** | `/issues\|pull\|discussions\|commit\|blob\|tree\|wiki` 和多仓库对比摘要不再参与合并，测试 `:773-774` 覆盖到了。漏网的子路径：正则只认这 7 种，其他子路径（`/security/advisories/GHSA-…`、`/compare/…`、`/actions/runs/…`、`/pulls`、`/raw/…`、`/milestone/…`）只会匹配到 `owner/repo` 前缀，然后被当成**可合并的仓库提及**。两条分别贴同一大仓库不同安全公告的帖子会被合成一条。建议反过来判断：`owner/repo` 后面只要紧跟 `/`，并且不是 `/releases/tag/`，就标为子路径。另外，第一个链接是 issue、第二个是仓库主页时，整条会被判为不可合并（偏保守，可以接受）。 |
| M3 | **关闭，有一处文档与代码不一致** | 连续 4 次失败就熔断（`:553`），致命错误 1 次就停（`:607`），mock 测试断言 `callsMade=1`。不一致：交流稿写的正则是 `quota\|rate.?limit\|429\|unauth\|login\|expired\|credit`，代码（`:551`）实际是 `unauth\|not logged in\|login required\|token expired\|insufficient.*credit`，**代码更窄，更好**，请改交流稿和 RESULT，别反过来改代码。建议 `429` 加上 `\b` 边界；`quota` 只要出现在 stderr 就会被判成致命错误，最好确认 agy 正常运行时 stderr 不会打出含 `quota` 的提示行（只有调用失败时才检查，误伤面不大）。 |
| M6 | **关闭** | `:80` 排除了通用周期帖，`:169-188` 要求合并的帖子相差 24 小时以内。比较对象是组里**第一条**的时间，不是最近一条，链式转帖超过 24 小时就不再合并（偏保守，没问题）。`anyone else` 会挡掉一部分真正的经验转帖（比如 "Anyone else seeing … token usage after update"），代价只是重复一条，不会丢条目。 |
| L1 | **关闭，但正则有回溯风险** | `Test-BarePrerelease` 现在只有一份实现，`0.5.0rc1` 这类写法也覆盖了。问题：`lead-key.ps1:42` 的 `(?:[-._]?[A-Za-z0-9]+)*$` 是典型的嵌套量词，分隔符可选，字母数字串的切分方式就有 2^n 种。tag 里关键词后面先跟一长串字母数字、再出现一个不在字符集里的字符（如 `+`、`~`），就可能长时间卡住。.NET 默认没有正则超时。等价、线性的写法是 `(?:[-._]?[A-Za-z0-9])*$`：每轮只吃一个字符，匹配的语言不变。顺带：`(?<=\d)(?:a\|b\|rc)\d+$` 会把十六进制短哈希 tag（如 `v2.0.0-7c1a3`）误判成预发布，只有在说明也不到 45 字符时才会被丢掉，低风险。 |
| L3 | **关闭** | `daily.md:3` 写明了 `IsFallback=true` 要按原文独立重判。 |
| M4 | 按说明处理 | 二分和致命错误的 mock 测试只在非 Windows、有 node 的机器上跑（`:837`）。所以「28/28」只在 macOS 成立，Windows 实际跑 27 项，**真实 agy.exe 在 Windows 上的二分和致命错误路径没有测试覆盖**。请在 RESULT 里按平台分开写。 |

**这次修复新引入或暴露的边界（都不阻塞签收）：**

1. snippet 里链接 release tag 的讨论帖，键会变成 `gh-rel:…`。于是它会参与预筛里「同仓最多 2 条 release」的名额（`triage-leads.ps1:135-154`），Top N 里也要和真正的 release 争同一个仓库的唯一席位。还可能因为仓库已知被标成 `KnownRepoUpdate`，规则回退时被划进 official 轨。建议同仓 release 名额只算 `Sources` 含 Feeds 的行。
2. 从 snippet 抽出的 Project（包括 issue/blob 子路径，比如 `v2ex.com/t/1262009` 的 blob 链接）在 `Get-OriginalScore` 里按代码站点加 +2，加上去掉讨论页的 -1，等于净升 3 分。子路径不合并已经做了，但加分没有跟着区分。建议 `Mergeable=false` 时不享受代码站点加分，或者只加 +1。
3. `Test-BarePrerelease` 只管预发布。V1 的 Top 12 里，`gh-rel:openai/codex@rust-v0.174.0`（T039）的 snippet 只有 `Release 0.174.0`，LLM 只看标题就给了 official 4 分。正式版不应该直接丢，但值得在 triage 输入里加一个 `notes_empty` 标记，或者在 `daily.md` 里提醒：正文为空的 release 要打开原页确认有没有实质内容。

---

## 二、V1 / V3 数据：哪些疑虑解除，哪些口径要收紧

**已解除：**
- 第一轮担心的「420s 固定预算会截断正常跑完的任务」已经被实测证实，新公式也已覆盖。我用 `calls` 遥测复算：14 次调用合计 484.8s，加上进程开销约 7s，和 491.7s 对得上。按旧的 420s 上限，第 12 次调用开始时累计 396.6s，结束时 430.8s，**会从第 13 块起回退（第 13、14 块共 39 条）**。交流稿写「第 12 块直接腰斩」不准确，请改成「第 13 块起回退 39 条」。
- 分块大小：在 agy 的 12000 字符上限下，实际每块 24-33 条，单次调用最长 65.7s，离 120s 的单次超时有将近一倍余量。`ChunkSize=35` 对 agy 是安全的。
- 整条链路在生产形态下跑通：`validCount 400/400`、0 次二分、0 块失败，Top 12 里 0 条回退、0 条空 alpha、同一仓库没有出现两次（我逐条看过 `top`），四条轨道各占 4/4/3/1，符合上限。
- V3.4 抽查：`gh:erkamyaman/rust-anything` 确实把几条 Reddit 帖合成了一行，Project 取的是仓库主页。`v2ex.com/t/1262009` 保留讨论键，Project 是 blob 链接，没有误合并，与交流稿描述一致。其余 5+12 条我没有逐条复核。

**口径需要收紧：**
1. **「提速 46.8%」不能这样写。** 旧版 925s 多出来的时间，主要应是失败调用的超时和重试（123 条回退）造成的，不是新代码处理得更快。两次运行的代码版本、入池组成和时段（悉尼 09:42 对 15:43，服务负载不同）都不一样，每边只有 1 次。建议改成「本次 14 块全部成功，用时 491.7s；旧版同输入有 123 条回退、用时 925s」，不算百分比，也不说是因果。另外，旧版 925s 和 `TimeoutSec=120` 的原始日志不在本轮给我的文件里，我没能核对。
2. 中位数：14 个值排序后，中间两个是 33.5 和 34.2，**中位数是 33.85s**，不是 34.0s。
3. 额度开销 4.24% / 1.56% 是**单次读数**，测量窗口里如果有别的 agent 在用同一家额度，数字会被污染。建议写成「约 4%（5 小时额度）/约 1.5%（周额度），单次实测」，3 天积压量下再复测一次。
4. 交流稿第三节没有 V3.3 的数据（只有 V3.4）。如果 V3.3 指的是第一节第 4 条对 95 条被挤掉条目的分析，那条结论（极端积压窗口下仍丢 2 条低赞好帖，常规窗口不裁切）我认可，但「常规 1 天窗口 100% 入池」只是推算，没有对应的运行记录，需要补一份常规日的 `poolBeforeCap`。
5. `test-discover.ps1` 的 28/28 要按平台写（见 M4）。

**留给 Windows 实机或接下来 3 天观察：**
- Windows 上真实 agy.exe 的二分和致命错误熔断路径（目前零覆盖）；Windows PowerShell 5.1 下 `merge-leads.ps1` 的新代码能不能正常解析（ASCII 已核对，但没实际跑过）。
- 心跳每天实际跑出的 `calls[].sec` 分布：如果出现单块超过 90s 或 `chunksFailed>0`，再调整每块 90s 的系数。
- 心跳选中 claude/codex 做 triage 时（35 条一块），单块耗时和 1260s 预算是否够用。
- `fatalRx` 在真实 stderr 上有没有误判。

---

## 三、签收结论

**有条件通过。** H1、H2、M1、M3、M6、L3 关闭，M2、L1 基本关闭，没有阻塞合并的问题。合并前或下一轮请补：

1. **（需补修，小）** 把 `lead-key.ps1:42` 改成线性正则 `(?:[-._]?[A-Za-z0-9])*$`，并补一条长 tag 加非法字符的用例。
2. **（需补修，小）** M2 子路径改成反向判断：`owner/repo` 后面跟 `/` 且不是 `/releases/tag/` 就算子路径，补 `/security/advisories/` 的用例。
3. **（口径）** 交流稿和 RESULT 里：去掉「提速 46.8%」的因果表述；「第 12 块腰斩」改为「第 13 块起回退 39 条」；中位数改为 33.85s；`fatalRx` 按代码实际写；测试数按平台分开写。
4. **（可选，进 NEXT）** 同仓 release 名额只算 Feeds 行；不可合并的 snippet Project 降低代码站点加分；正文为空的正式 release 加标记；`fatalRx` 的 `429` 加 `\b`；默认预算设上限（比如 3600s）。
