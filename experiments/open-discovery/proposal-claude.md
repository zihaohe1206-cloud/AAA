# 第一轮独立提案 · Claude

没读 proposal-agy.md，保持独立。依据只来自仓库里的代码和数据。

## 1 根因：五处在杀线索

**A. 词表冻结，渠道缺位。** `heartbeat.ps1:691` 每天沿用 `last-sample.json` 的 interest。12-03 用的还是 `agent,skill,video,search,verification,workflow`。`discover.ps1` 里写死了 HNQuery 6 个、YouTubeQuery 4 个、Subreddit 4 个，V2EX 只读 `create` 节点。Google 员工发布 agy 动态主要走 X、官方博客、GitHub release/issue 和 r/GoogleAntigravity，这几处采样一处都没覆盖。`watch-releases.ps1` 只看账本里已搁置或已采用的仓库，所以从没见过的项目根本进不来。

**B. 截断过早，只拿标题。** Reddit 名额 = floor(take/4)，12-03 每个版块 6 条、共 25 条，按赞取，结果被「Flip it back」「Context Window」这类梗图占满。`reddit-weight` 实验早已发现好线索都在低赞的亲手帖里，采集却按赞取，两者矛盾。字段里没有 selftext，经验帖的价值在正文，下游只看标题判断不了。HN 要求 points≥3，刚发出的官方帖过不了这一关。

**C. 打分有结构性上限。** `Get-OriginalScore` 的规则：讨论页 −1，YouTube/X/新闻 −2，标题含 announce/introduc/launch −1，GitHub 链接 +2。算下来 Reddit 帖最高约 3 分，带仓库的标题轻松拿到 5–6 分，官宣「Introducing X」只有 2 分。实例：
- 12-01「Google Antigravity custom-agent reverts 4x price increase」1 分，排第 34；
- 12-01 YouTube「What 1,000 Hours of Claude Code Taught Me」1 分；
- 12-02「Use of the official agy CLI from Claude Code is now explicitly allowed [r/ClaudeCode 94]」1 分，排第 33 左右，这正是用户说的漏网之鱼；
- 同时 path-of-exile-build-planner 因为「skill trees」命中 Topic 正则，拿 4 分排第 8。

Topic 正则本身就是一张固化的产品名单。

**D. 用一类目标调出的排序被当成了全局排序。** `rank-signal` 的池子全是 HN，标准是「可复现的作者原作」，所以它证明的只是「Show HN 新工具」这一类排得好。官方变更和经验帖两类从没测过。反证：12-01 日报 3 条入选里有 2 条来自第 26、34 名，是 agent 违反「取前 12」才捡回来的。

**E. 没有回流，也不容错。** 账本只用来去重，核实中见到的新实体、新域名、新版块不会变成第二天的采样入口。12-03 有 3 个源失败，样本 `complete=false`，discover 退出码 1，心跳连败 3/3，当天日报断了。一个源挂掉就整天停摆。

## 2 分层架构：先收全，再分轨评

### 收集层：按渠道收，不按词收

- 原则：渠道本身就是过滤器，r/GoogleAntigravity 不需要关键词。只有全文搜索类的源（HN Algolia、YouTube）才用词，而且词由数据生成（见下文「防退化」）。
- 要补的源（都免登录，标「待测」的今天先试读）：
  1. **厂商面**：GitHub `releases.atom` 和官方博客 RSS。名单不手写，从账本和采样里出现过 ≥2 次的 GitHub org 自动生成，例如 google-antigravity、openai、anthropics。官方仓库的 issues 用公共 API `?sort=updated`（60 次/小时够用）读维护者回复，agy #1890 就是这类。
  2. **Reddit 改成全量新帖加正文**：Arctic Shift 加 `selftext` 字段，截前 500 字，不按赞截断。版块名单由帖子里提到的 r/xxx 和账本 via 动态扩充。
  3. **X**：不登录、不用 Nitter、不冒充 UA。只走 HN `from?site=x.com` 加 oEmbed 核署名。员工帖通常会同步到官方博客、GitHub 或 Reddit，从这几处间接覆盖。Bluesky 公共搜索接口待测。
  4. **中文**：V2EX 改读全站 latest 接口，不限节点，相关性交给下一层。linux.do 的 RSS 待测。小红书 xhs-reader 要用户登录、目前只能在 Mac 上跑，只做主动检索，不进默认采样。抖音保持「拿到链接才读」。
  5. **独立博客**：HN 投稿里反复出现的个人域名自动收进 `feeds.opml` 读 RSS；Lobsters 和 dev.to 的 tag 接口已实测可读。
- 要降的源：skills.sh 和 Trendshift 照采，但只作为信号字段，不单独占核实名额。
- 存储：每天全量写 `raw.jsonl`，字段为标题、摘要或正文前 N 字、作者、来源、互动数，预计 500–1500 条，不按 12×天截断。
- 容错：单个源失败只记缺口，其余照常往下走。

### 评价层：LLM 全量粗分 + 分轨配额 + 探索位

1. **确定性去重**，沿用 `merge-leads` 的身份键。
2. **LLM 全量粗分**：用最低档（Codex low 或 neon-low），每批 50 条，只给标题、摘要、来源和互动数，不跟链接，既省钱又减少注入面。输出固定 schema：
   - track：官方变更 / 一线经验 / 新工具 / 研究 / 行业新闻 / 无关；
   - entities：模型认出的产品和项目名；
   - actionable：0–2；
   - 一句理由。

   粗估 1000 条约 80k 输入 token，实际额度消耗用 dispatch 记录实测。
3. **分轨配额代替全局前 12**：官方变更 ≤4，经验帖 ≤4，新工具 ≤4，另留探索位 2 条（entities 含账本没见过的实体但分数低，或从「无关」里随机抽）。轨内用 LLM 分排序，现有 Score 只在「新工具」轨里做同分时的次序，因为它只在这一类上被验证过。
4. **防偏置**：
   - 两家不同模型各自粗分，分歧大的条目直接进核实；
   - 每天抽 5 条被判「无关」的复核，记假阴性率；
   - 粗分结果里出现指令性文字，放进「可疑指令」节；
   - 固定一套回归集，模型升级后复跑。

### 防止退化回固化列表

- `entities.jsonl`：粗分抽出的新实体，在 ≥2 个独立来源出现过，次日自动成为 HN/YouTube/Reddit 的搜索词；7 天没再命中就过期。
- 新渠道：核实时追到的域名、版块、作者 RSS 记为 via。累计有 2 次有用就自动加入 OPML 或版块名单；30 天没贡献就退出，权重沿用 METHOD 的公式。
- 让 `check-docs` 统计脚本里硬编码产品名的数量，只许减不许增。Topic 正则最终删除。

## 3 主动和被动怎么配合

保留主动检索，但只做由当天数据驱动的追问，不维护词表：
- 对粗分里新实体的前 3 名，各搜一次原作。
- 本机实际在用的 CLI（`quota.ps1` 和 inventory 盘点出来的 claude、codex、agy 及其版本）各查一次官方 release 和 changelog。这份「固定关注」来自本机环境，不是人工列表，换工具它就跟着换。

结果标 `source=active`，进入同一个 raw 池，走同一套粗分，不享受特权。每天最多 6 次。

## 4 今天能跑完的对照实验

- **数据**：重放 12-01 和 12-02 两个窗口。可以回看的源按新架构对同一窗口重采：Arctic Shift 加正文、HN、releases.atom、博客 RSS。V2EX 和 YouTube 是快照，无法回看，在结果里注明。
- **对照组**：A = 现行 `merged.json` 前 12；B = 新架构分轨后的 12 条（4+4+2+探索 2）。
- **召回金集**：跑 B 之前写死，内容是两期日报的入选和页脚条目：OpenAI 弃用、Google 训练退出开关、agy 4x 撤回、agy 获准在 Claude Code 里用、canary、Skill-Venus。指标是金集里有几条进了前 12。
- **精度**：A∪B 打乱后盲评。严标准模板的相关性要扩展到官方变更和经验帖，也必须在跑 B 之前写死；另加一道「旧版就能答对」的 Show HN 题，用来发现退步。评委用 Codex low 和 agy low，Claude 不当评委，因为方案是 Claude 设计的。
- **不退化**：A 里两位评委都给 2 分的条目，在 B 里仍要入选，或者进了 B 的同轨候选。
- **成本**：每一步前后各跑一次 `quota.ps1` 取差值，同时记 token、采集耗时和条数。
- **通过线**：金集召回比 A 至少多 2 条；盲评总分 ≥A；0 分条数不增加；每天额外消耗不超过任一家 5 小时额度的 5%。
- **局限**：两天样本太少，结论只算初步，之后再滚动跑 3 天复测。

## 5 反对的做法

1. **往 Topic 或 HNQuery 里加 antigravity、agy、gemini cli、pi。** 修好了今天的漏，又给明天埋了漏；agy、pi 这种短词还会大量误中，「skill trees」已经是先例。
2. **让 LLM 直接从全量里挑 12 条。** 这只是把固化列表换成了模型的先验，会偏向标题党和模型熟悉的厂商，还会被标题注入。必须有分轨、探索位、双模型和抽检。
3. **按热度扩容来「收更多」。** 按赞取的 Reddit 前 12 只拿到 3–8 分。要扩的是覆盖面（更多版块、全量新帖加正文），不是更多热门帖。
4. **抓 X 时用 cookie、Nitter 或冒充 UA。** 越过边界，也不稳定，METHOD 里已经有冒充 Googlebot 的前车之鉴。
5. **把单类盲评的结论推广成全局排序。** `rank-signal` 只证明了「HN 新工具」这一轨。每一轨都要单独验证。
6. **把全量 raw 直接塞给写日报的 agent。** 上下文会爆，注入面也随之变大。写日报的 agent 只拿约 12 条入选，外加每轨落选的一行摘要。

## 可疑指令

本轮读到的分片标题和仓库文件里没有发现写给 agent 的指令。
