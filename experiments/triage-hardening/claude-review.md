# Claude（Opus 5.5）第二家通审与实验批判：triage-hardening（提交 5985d04）

日期：2026-12-04（悉尼）。审阅范围：`AGENTS.md`、`METHOD.md`、本目录 `PROTOCOL.md` / `RESULT.md` / `commit-5985d04.diff` / `run_bench2a.ps1` / `*-triaged.json` / `blind-scores.json`，以及 `tools/merge-leads.ps1`、`tools/triage-leads.ps1`、`tools/heartbeat.ps1`（第 694–702 行）、`tools/platform.ps1`、`tools/knowledge.ps1`、`tools/prompts/daily.md`。
方式：只读源码和数据，没有运行任何脚本，也没有调用 agy（没有花额度）。下文的「推算」都是根据日志估出来的，要用第 3 节的验证项实测。

---

## 0. 一句话结论

改动方向对，多数机制在单测层面也成立，但有两处高严重度问题。**(H1)** 新加的 420 秒总时长上限，很可能比一次正常的 12 块 agy 粗分还短。这个上限从来没在真实 CLI 延迟下跑过：After 组用的是 `mode: fixture`，模拟 CLI 是零延迟，所以生产环境的回退率可能反而高于旧版的 30.75%。**(H2)** 从摘要提取出项目链接后，讨论帖自己的去重键被丢掉了，账本去重和用户反馈对这些行都会失效。实验部分：端到端盲评 +4 分基本可以由「去掉 2 条空 alpha」一项解释；分层入池的「6/6 召回」是循环论证；而且没有报告分层抽样把哪些来源挤掉了。

---

## 1. 代码通审

### 高

**H1. 总时长预算很可能截断正常运行，而这条路径没有被任何对照覆盖**
- 位置：`tools/triage-leads.ps1:553`（`$maxElapsedSec = [math]::Max($TimeoutSec * 3, 420)`）、`:563-568`；联动 `tools/heartbeat.ps1:698`（`TimeoutSec = 120`），所以生产环境的预算正好是 420 秒。
- 推算依据：`.agent/heartbeat.jsonl` 显示今天 merge 完成于 01:42:01Z（`mergedUtc`），sample 步骤结束于 01:57:27Z，旧版粗分约 925 秒。旧版大约 7 块（每块 60–66 条），其中 2 块各失败 2 次。如果按 120 秒超时算，失败耗掉约 480 秒，剩下 5 个成功块约 445 秒，**每块约 89 秒（约 61 条）**。按「固定开销约 15 秒 + 每条约 1.2 秒」线性外推，35 条一块约 55–60 秒；400 条切成 12 块，总耗时约 **660–720 秒，超过 420 秒**。照这个估计，大约 7 块做完后预算就到了，剩下约 5 块（约 150–175 条，**37–44%**）走规则回退。这比旧版 30.75% 还差，只是现在被 `chunksFailed` 计数，看起来像「可控降级」。
- 为什么没被发现：After 组是 fixture（`after-triaged.json` 里是 `"mode": "fixture"`、`"chunksTotal": 0`），2A 的 mock 没有任何延迟（`run_bench2a.ps1:18-35` 失败时立刻 `exit 1`）。所以「size25 下 38 次调用、400/400」在真实环境里不成立：每次超时要花 120 秒，3–4 次超时就把预算用光了。
- 附带问题：预算只在发起调用前检查（`:563`），一个在第 419 秒发起的调用还能再跑 120 秒，所以实际上限是 540 秒，而不是 420 秒。
- 建议：预算按块数缩放，比如 `max(TimeoutSec*3, chunksTotal * 期望单块秒数 * 1.5)`，或者直接由 heartbeat 传一个明确的 `-BudgetSec`。在 `triaged.json` 里按次记录每次调用的耗时、条数、退出码（`calls: [{n, items, sec, exit}]`），下一次生产运行就能直接校准。**合入前先做验证项 V1。**

**H2. 从摘要提取 Project 后，讨论帖自身的键没有进入分组键，导致账本去重和反馈失效**
- 位置：`tools/merge-leads.ps1:127-141`。讨论帖的 `Url` 属于 `$discussion` 主机，所以 `Get-IdentityKey` 返回空，`$urlKey` 为空。提取成功、而且仓库没有入账时，`$keys = @($projectKey)`（`:139`），**`reddit:xxx` / `v2ex.com/t/N` 不在 `$group.Keys` 里**。
- 后果 1（账本）：`knowledge.ps1:94` 记账用的是 `Get-LeadKey($Add.url)`。日报 agent 打开 Reddit 帖并记账后，账本里是 `reddit:xxx`。下一轮采样窗口重叠时（心跳最长回看 5 天，`heartbeat.ps1:692`），同一帖子在 `merge-leads.ps1:206` 判 Known 时只看 `gh:org/repo`，于是**读过的帖子又以「未见」浮到前面**。旧版里这条线索的键就是 `reddit:xxx`，能正确判为 Known，所以这是退步。
- 后果 2（反馈）：用户对 Reddit 链接 `feedback.ps1 -Verdict unwanted` 以后，`:255-267` 遍历 `$byKey[$row.Key].Keys` 时找不到 `reddit:xxx`，-10 就不生效。
- 建议：讨论帖自身的键**始终**作为别名加进 `$keys`（放在 projectKey 后面，保持 `$keys[0]` 为项目键）。「提到已知仓库的讨论帖不沉底」这一保护不受影响，因为那条保护针对的是提取出来的键，不是帖子自己的键。补回归测试见 V2。

### 中

**M1. 合并时 Title 取最新一次出现，热度数字跟着被覆盖，影响分层入池和回退分**
- 位置：`merge-leads.ps1:224-228`（`$time -gt $row.TimeUtc` 时整条换成新标题）；热度靠解析标题尾标得到：`triage-leads.ps1:107-118`（`Get-TitleEngagement`），用在 `:184-191`（分层桶内 HiEng/Eng）和 `:227-229`（`New-RuleRow` 的 highEng/medEng）。
- 场景：`Introducing Amazon Ergo [r/LocalLLaMA 1154]` 晚些时候被转到一个小版块 `[r/xxx 3]`，合并后行标题变成 `[r/xxx 3]`，Eng 从 1154 掉到 3。这次新增的标题合并和摘要合并（rust-anything 合 4 条）**放大**了这个老问题。
- 建议：合并时保留 `MaxEngagement` 字段（或保留热度最高那次出现的标题），triage 读这个字段。

**M2. 摘要只取第一个链接，会把 issue/PR 链接和「替代品列表」误当成帖子主体，误合并后静默丢线索**
- 位置：`merge-leads.ps1:48`（正则只匹配 `owner/repo` 前缀，`/issues/123`、`/pull/`、`/discussions/`、`/blob/` 都会落到仓库键上）、`:62`（返回第一个命中）。
- 场景 A：两个不同的帖子分别报告 `github.com/ggml-org/llama.cpp/issues/...` 里的两个 bug。如果该仓库没有入账，两帖会合并成一行，后出现的标题和 Url 覆盖前者，`:224-228` 会让前一个帖子从候选表里消失。
- 场景 B：「我做了 X，对比 github.com/foo/Y」这类帖子提取到的是对比对象 Y。
- RESULT 只报告了召回（16→0），**没有报告精度**：520 行里有多少组摘要合并、标题合并是错的，没有人工核过。
- 建议：(a) 路径里带 `/issues|pull|discussions|commit|blob|tree|wiki` 的链接只补 `Project` 供打开，不当合并键；(b) 摘要里出现 2 个以上不同仓库时，只补 Project，不参与合并；(c) 补一次精度审计（V3 的第二部分）。

**M3. 熔断只在「从未成功」时触发，中途断供（额度耗尽、登录过期）照样耗满调用上限**
- 位置：`triage-leads.ps1:557`（`$consecFails -ge 4 -and $rawScored.Count -eq 0`）。
- agy 额度在跑到中途时用完，是本项目真实可能发生的情况（`quota.ps1` 只在开跑前查一次）。之后每块都会走「35 失败 → 17/18 失败 → 8/9 失败 → 重试」，最多跑到 `maxCalls`（约 36 次），每次失败如果要等超时，还会一直跑到时间预算。
- 建议：连续失败 ≥4 次就熔断，不管之前有没有成功过；另外在 stderr 里识别 quota、rate、auth、login 这类错误，一出现就整体停下。

**M4. Windows 下的二分回归测试很可能不成立（未实测，推断）**
- 位置：`tools/test-discover.ps1` 新增检查（diff 第 306-308 行），在 Windows 上用 `agy.cmd` 写 `node "mock.mjs" %*` 转发参数。
- 提示词由多行 preamble 和含双引号的 JSON 组成，经 cmd.exe 的 `%*` 转发时，换行会截断参数、引号会被重新解析，mock 的 `/Input items:\s*(\[...\])$/` 很可能匹配不上，于是 `exit 2`。结果要么测试在 Windows 上失败，要么覆盖率失真。真 agy 是 `.exe`，不经过 cmd，所以生产不受影响，但 RESULT 说「兼容 5.1 与 7」，而 Windows 7 下这一项还没跑过。`test-dispatch.ps1` 的 `agy.cmd` mock 走的是另一套参数，不能当作旁证。
- 建议：Windows 下改用 `node` 编译出的 `.exe` 包装，或者让 mock 从环境变量或临时文件读取提示词；交给 NEXT 第 12 条 Windows 复测时一起跑。

**M5. 同仓 release 入池前按「最新 2 条」硬裁，可能把带实质内容的旧版本裁掉**
- 位置：`triage-leads.ps1:144-158`。按 TimeUtc 取最新 2 条，没有考虑 Snippet 长度和内容。像 Claude Code 这样 3 天发 4 个版本的项目，大功能在第 2 新的版本、最新 2 个是 hotfix 时，有内容的版本根本到不了 LLM 那一步；而 Top N 本来就有同仓 1 席的上限。
- 建议：同仓 release 合并成一行（标题取最新版本号，Snippet 把各版说明拼起来并截断），而不是丢掉。

**M6. 归一化标题合并对通用标题会误合并**
- 位置：`merge-leads.ps1:68-74`（长度 ≥24 就合并）。像 `Weekly self-promotion and showcase thread`、`What is the best local model for coding right now` 这类 automod 或常见问题，在不同版块是不同的讨论，会被合成一条。
- 建议：标题合并加一个条件，要求同一作者或 24 小时内出现；或者先在 V3 的精度审计里看实际误合并率再决定。

### 低

- **L1** 空预发布判定写了两份（`merge-leads.ps1:77-84`、`triage-leads.ps1:89-98`），以后改一处容易漏另一处，可以挪进 `lead-key.ps1` 共用。另有两个漏判、误判：Python 风格的 `0.5.0rc1`、`1.0.0a1`、`b2` 不带分隔符，判不出来；真实说明短于 45 字符的预发布（如 `Fix crash on startup (#123)`）会被**入池前直接剔除**（`:134`），不只是扣分。
- **L2** `Select-ScoreTieredRoundRobin` 的补位阶段，第二轮会放开同仓上限（`triage-leads.ps1:305` 的 `foreach ($enforceRepoCap in $true, $false)`）。RESULT 写「同仓最多占 1 席」说过头了，应改成「Tier 1/2 阶段最多 1 席，补位不足时放宽」。
- **L3** `tools/prompts/daily.md:3` 没有提到 `IsFallback`。日报 agent 只能靠 `Why='rule-fallback'` 自己去猜，建议加一句「`IsFallback=true` 的行没有经过语义评审，入选前要按原文重新判断」。
- **L4** 同仓家族上限只认 `gh:` / `gh-rel:`（`triage-leads.ps1:100-105`），HF 模型、Space 以及同一篇 arXiv 的多个版本不受限制。眼下影响小。
- **L5** PowerShell 7.0–7.4 没有 `-DateKind`，`TimeUtc` 会变成 DateTime，`triage-leads.ps1:192` 的 `[string]$_.TimeUtc` 得到 `MM/dd/yyyy ...`，跨年时按字典序排会出错。本机是 7.7，不受影响；Windows 公共 pwsh 的版本需要核对一下。
- **L6** 文档前后不一致，建议改正：PROTOCOL 写 17 条 `Project=$null`，RESULT 写 16 条；PROTOCOL 写 6 组召回「前 0/6」，RESULT 写「前 1/6」；PROTOCOL 说冗余 7 条（4 跨帖 + 3 组），RESULT 实测只少了 6 条；PROTOCOL 写 fallback 占 4/12，2B 写 Before 2/12，两者条件不同，需要分开说明。
- **5.1 / ASCII 边界**：通读两个脚本的新增部分，没有发现非 ASCII 字面量（`[char]0x2026`、正则里的 `一-鿿` 都由 .NET 正则解析，没问题）；`[ordered]` 的 `.Contains()`、`Stack[object]::new()`、`Sort-Object` 哈希表表达式在 5.1 下都能用。LLM 路径依赖 `ProcessStartInfo.ArgumentList` 和 `Task.IsCompletedSuccessfully`，只能在 7 下跑，但 `:498` 已经让 5.1 走规则回退，这一边界正确。**这部分我没有发现问题**，不过按 AGENTS 的要求，仍需在 Windows 的 `powershell` 下实际跑一遍。

---

## 2. 实验设计与结论批判

### 2.1 端到端盲评（第 4 项）：混杂变量太多，+4 分不能归功于整套改动
1. **打分模型和条件都不同**：Before 是 agy `gemini-4-neon-low`、64 条一块、经 CLI 调用、277/400；After 是 `flash` 子 agent 在会话里按 35 条一块打分、400/400、`mode: fixture`。打分模型、完整度、调用方式三处同时变化，再加上入池集合也变了（分层抽样）。RESULT 把它们放在一张表里说「After > Before」，算不上对照。
2. **增益来源大部分可以由一项改动解释**：Before 的 0 分只有 2 条，就是两条空 Codex alpha（`blind-scores.json` B01 一类）。只要去掉空预发布、用任意 2 分条目补上，总分就是 17 − 0 + 4 = 21，**正好等于 After**。所以这次盲评不能为分层入池、回退封顶、二分重试提供证据，最多证明「空 alpha 是噪音」，而这一点不用盲评也知道。
3. **样本太小**：每组 12 条，单评委。按 METHOD「样本少时写明只是初步结果」，+23.5% 这类百分比应当去掉。
4. **评委独立性**：评委所属模型家族要写明。如果和 After 的打分者 flash 同属 Gemini，两者的偏好相关，会抬高 After。
5. 「新增跨源实体 7→12」直接受 validCount 影响（277 和 400 条参与抽实体），不能算质量指标。

### 2.2 入池召回（第 1 项）：循环论证，并且只报了得、没报失
1. **6 组「非关键词高信号线索」是看过 Before 丢了什么之后才挑的**，再用「After 召回 6/6」去证明，这是事后选样（PROTOCOL 虽然写成了预注册，但挑选依据就是被截掉的那 126 条）。
2. **没有报告代价**：池子还是 400 条，After 让 V2EX、HN Broad、Lobsters、HN 都到了 100%，那么挤出去的 95 条（495−400）来自哪里？按 Round-Robin 等份分配的机制，必然出自体量大的 Reddit、YouTube、GitHub Trending。RESULT 一个字没提，这是典型的**幸存者偏差**，只展示了赢的那些来源。
3. 「V2EX 100%」是等份 Round-Robin 碰上小桶时的必然结果，算不上发现。真正要回答的问题是：小桶内容整体的 LLM 平均分和大桶尾部的平均分相比如何。可以直接用 After 组 fixture 里的分数算各来源平均分，再和被挤出的那部分比（要先给被挤出的条目打分）。
4. 只看入池，不看最终结果：6 组里最后进 Top 12 的，看起来只有 Amazon Ergo。

### 2.3 故障模拟（2A）：故障模型对二分天然有利，而且没有时间维度
- 故障按条数阈值触发（>45、>25 条就失败），正好是二分能解决的那类；真实失败更常见的是随机超时、限流和额度耗尽，这几类二分帮不上，还会多花调用。
- mock 零延迟，所以总时长预算这条最关键的生产约束完全没测（见 H1）。
- `dead` 场景「旧版最坏约 28 分钟」是按 120 秒乘次数算出来的，新版却没有按同样方式算耗时，两组口径不一致。
- 结论只能收紧为：**「在条数敏感型故障下，二分能恢复覆盖」**，不能写成「故障自愈 +92~100pp」。

### 2.4 固定评分消融（2B）和金集回放（第 3 项）
- 2B 里「回退抢位降到 0」是**改动定义带来的必然结果**（回退封顶 3，而 Tier 1 要 ≥4），属于单测，不算实验证据。保留可以，但不该和其他实验放在同一层级。
- 第 3 项「b2-raw 9→10/14」：+1 落在 14 条样本的噪声范围内，只能说「没有退步」。另外要说清楚：新的分层入池会改变 400 条池的成员，而 b2-raw 只给旧池成员打过分，新池里没有 LLM 分的条目在回放时是变成回退行，还是被排除了？如果是前者，回放结果混进了回退规则的效果。
- 金集当初是谁出的题、出题时有没有参考过本次改动要修的模式，也要写明（METHOD「题目由改文件的人出时，要另加一题旧版就能答对的」）。

### 2.5 哪些结论站得住，哪些要收紧

| 结论 | 判断 |
| --- | --- |
| 摘要链接提取让 16 条 `Project=$null` 有了可以打开的原作入口 | **成立**（召回）；精度未知，H2 的回归要先修 |
| 空 alpha 入池 9→0、Top 12 不再出现空 alpha | **成立** |
| 回退行不再进 Tier 1 | **成立**，但这是代码定义，不是实验结论 |
| 同仓 Top N 单席 | **基本成立**，表述要按 L2 收紧 |
| 分层入池消除关键词偏见、召回高信号 | **证据不足**：循环选样，没有报代价 |
| 二分 + 熔断让粗分在生产中更稳 | **未证实，可能更差**（H1）。只在零延迟 mock 下成立 |
| 端到端质量 +23.5% | **不成立**，混杂变量太多，增益可以由空 alpha 一项解释 |

---

## 3. 最值得马上验证的 3 项

### V1（最优先）：真实 agy 延迟下的生产形态复跑，校准 H1
```powershell
# 在副本目录里跑，不碰 runs/2026-12-04 的原件
$d = 'experiments/triage-hardening/live-1204'
New-Item -ItemType Directory -Force $d | Out-Null
Copy-Item runs/2026-12-04/merged.json $d/
./tools/quota.ps1                                 # 先确认 agy usable
$sw = [Diagnostics.Stopwatch]::StartNew()
pwsh -NoProfile -File tools/triage-leads.ps1 -Dir $d -Agent agy -TimeoutSec 120 *>&1 | Tee-Object $d/run.log
$sw.Elapsed.TotalSeconds
Get-Content $d/triaged.json -Raw | ConvertFrom-Json | Select-Object mode,inputCount,validCount,fallbackCount,chunksTotal,callsMade,chunksBisected,chunksFailed
```
- 先给脚本加上逐次调用的耗时记录（`calls[]`），否则只能看到总耗时。
- 验收：`validCount ≥ 380/400`，并且没有出现 `time budget reached` 警告。不达标就把预算改成随块数缩放，再复跑一次。约 12–20 次 agy low 调用，派活前用 `quota.ps1` 查一下。
- 附带收获：这一次的 400 条真实 agy 评分可以当 V3 的统一打分底稿，消除 2.1 里「不同打分者」的混杂。

### V2：H2 和 M1 的回归测试（纯离线，加进 `test-discover.ps1`）
在新增的 merge 检查里加两个断言：
1. 账本写入 `{"key":"reddit:aaa111"}`，线索 `Url=https://www.reddit.com/r/ClaudeAI/comments/aaa111/`，`Snippet` 里含没入账的 `https://github.com/org/newrepo`。**期望**：合并后该行 `Known -eq $true`，`$byKey` 别名里包含 `reddit:aaa111`；另外对这个 Reddit 链接写一条 `unwanted` 反馈，期望 `Feedback -eq -10`。修复前两条断言都应失败。
2. 同一标题的两次出现：较早的是 `[r/LocalLLaMA 1154]`，较晚的是 `[r/tiny 3]`。**期望**：合并行保留 1154（新字段 `MaxEngagement`，或者标题取热度最高的那次出现），并且 triage 分层时 `HiEng = 1`。
- 在 `pwsh` 和 `powershell` 下各跑一次 `tools/test-discover.ps1`，读完输出。

### V3：换一天做样本外对照，统一打分者，同时补报代价和合并精度
1. **样本外**：用 `runs/2026-12-03`（或明天的 12-05）的 merged.json，旧版 `752549b` 和新版 `5985d04` 各跑一次入池（`-TriageFixture` 用 V1 那样的**同一份** agy 评分，给两组入池的并集打分，两组只有代码不同）。
2. **事先锁定高信号集**：在看两组入池结果之前，由第三方（比如 Codex 或者没有历史的 Claude 子 agent）从全部未见线索里挑 10 条「值得进日报」的，写进文件并记下哈希，然后再统计两组的入池召回和 Top 12 召回。
3. **报代价**：分来源列出新旧两组的入池数，以及**被挤出条目的 LLM 平均分**和各来源入池条目的平均分对比。如果被挤出的 Reddit/YouTube 尾部平均分不低于 V2EX 补进来的那部分，分层等份就要改成「按来源历史有效率加权」（可以复用 `knowledge.ps1 -Plan` 的来源权重）。
4. **合并精度审计**：从 `merged.json` 导出所有由摘要提取或标题合并形成、含多次出现的组（需要 merge 输出 `MergedBy`/`Sightings` 字段，或者临时加调试输出），人工逐组判对错。精度 <90% 时，按 M2 和 M6 收紧。
5. Top 12 盲评要用两名不同家族的评委（Claude 和 Codex 或 agy），报告 2 分条数、0 分条数和评委一致度，不报百分比增益。

---

## 4. 给 Antigravity 的讨论问题

1. 2B 和第 3 项回放时，新池里没有 LLM 分的条目是怎么处理的（回退行还是排除）？
2. 盲评评委是哪个模型、哪个档位？
3. 420 秒这个数是怎么定的？有没有参考今天 agy 单块的实际耗时？
4. 分层抽样实际挤掉的 95 条，来源分布是什么？
