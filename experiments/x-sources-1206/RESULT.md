# X 聚合站盲评（2026-12-06）

起因：用户问为什么 X 不进采样，随后转来希平 2026-11-24 的帖子（12 个创作者热点站，[x.com/xiping_ai/status/2125052785674907703](https://x.com/xiping_ai/status/2125052785674907703)），要求“都比一下，用结果来对比，看哪些值得留”。

## 做法

- **候选**：帖子里与 X 有关的 6 个站，加 HN 的 x.com 入口（[SOURCES](../../SOURCES.md) 原有的间接办法）和现有流程做对照。今日热榜、NewsNow、BlueV、Google Trends、TikTok 没有进盲评：前两个是国内泛热榜（NewsNow 接口返回 500），BlueV 只返回品牌演示页，后两个只给热度、不给条目；GitHub Trending 已经在采样里。
- **取样**（全部免登录，各站选它最贴近 AI 的视图）：

| 来源 | 怎么取 | 池子 |
| --- | --- | ---: |
| AIHOT | 开放 API `api/v1/items`（精选），保留 12-04 以后的 | 21 |
| SoPilot | 内置浏览器 `rank/tweets?range=7d&category=AI` | 63 |
| xfeed | 内置浏览器首页「最近热门」，前 50 | 50 |
| X榜单 | 内置浏览器 `posts/` 的 AI 栏「增速最快·近 12 小时」 | 40 |
| XHunt | 内置浏览器 `tweets?group=cn&hours=24&tag=ai` | 25 |
| 推楼1号 | 内置浏览器首页实时热帖（没有 AI 筛选） | 15 |
| HN x.com 入口 | Algolia 7 天内 url 含 x.com 的投稿，只留帖子 | 2 |
| 现有流程（对照） | `runs/2026-12-06/merged.json` 账本未见过的前 12 | 12 |

  原始链接在 [raw/](raw/)。xfeed、X榜单、推楼1号用 curl 访问都被 Cloudflare 挡住（403），在内置浏览器里能直接打开，我没有手动做任何校验。
- **抽样**：排除账本已有的条目，每个来源抽 8 条（HN 只有 2 条），种子 1206，同一条帖子出现在多个来源时每个来源都计一次。共 58 条（[key.json](key.json)）。X 帖子的正文由 `api.fxtwitter.com` 免登录取得并写进提示词，44/44 取到。这样评委不用打开 x.com，各来源给出的信息量一样。生成脚本：`python3 -I experiments/x-sources-1206/build.py`。
- **盲评**：来源隐去、顺序打乱，用同一份严标准 0/1/2 提示词（[prompt.md](prompt.md)）。原计划派给 agy 和 Claude；agy 报 `User location is not supported for the API use`（见下文），Codex 没有套餐，所以第二位评委改用 Sonnet 子 agent。Claude（Opus 5.5 low）和 Sonnet 都属于 Claude 家族，独立性不如跨厂商。
- **计分**：`python3 -I experiments/x-sources-1206/score.py`。

## 结果

| 来源 | 池子 | 抽样 | Opus 均分 / 2 分 / 0 分 | Sonnet 均分 / 2 分 / 0 分 | 两家都 ≥1 |
| --- | ---: | ---: | --- | --- | ---: |
| SoPilot AI 7d | 63 | 8 | 0.12 / 0 / 7 | 0.12 / 0 / 7 | 1 |
| xfeed 最近热门 | 50 | 8 | 0.75 / 1 / 3 | 0.88 / 0 / 1 | 5 |
| X榜单 AI 12h | 40 | 8 | 0.50 / 1 / 5 | 0.88 / 2 / 3 | 3 |
| XHunt 华语 AI 24h | 25 | 8 | 0.25 / 0 / 6 | 0.50 / 0 / 4 | 2 |
| 推楼1号首页 | 15 | 8 | 0.38 / 0 / 5 | 0.50 / 0 / 4 | 3 |
| AIHOT | 21 | 8 | 0.50 / 1 / 5 | 0.38 / 1 / 6 | 2 |
| HN x.com 7d | 2 | 2 | 0.50 / 0 / 1 | 0.50 / 0 / 1 | 1 |
| 现有流程前 12（对照） | 12 | 8 | 0.88 / 1 / 2 | 1.12 / 2 / 1 | 6 |

两家完全一致 46/58，相反意见（一家 0 分、一家 2 分）0 条。

**两家都给 2 分**的有 3 条：对照组的 `google/elephant-goldfish-model`（已在 12-05、12-06 的采样里），AIHOT 的 Comfy Agent 进入 ComfyUI Desktop（官方博客），X榜单的宝玉推荐 Anthropic 两篇 AI 原生 SDLC 文章（claude.com/resources）。**一家给 2 分**的：xfeed 的 Firecrawl 新文件解析器、X榜单的 DIYgod `pinky`（MCP 让 agent 操作真手机）、对照组的 `warm-worktrees`。

查了 12-04 到 12-06 三天的 `merged.json`：Comfy Agent、Anthropic SDLC 文章和 pinky 都**不在现有采样里**，算是 X 侧真正补进来的东西；Firecrawl 在 12-04 出现过。

## 结论与去留

- **现有流程仍然最好**（两位评委均分都最高）。X 聚合站是补充，不是替代。
- **AIHOT：采用，接进 Feeds。** 均分中等，但它是唯一提供开放接口的（匿名 REST、RSS、MCP，不要密钥），覆盖 X 帖子和官方博客，并贡献了一条两家都给 2 分、现有采样没有的条目。接法：在 `tools/feeds.json` 加一行；`discover.ps1` 的 RSS 分支新增可选字段 `linkFrom: "description"`，取描述里第一个站外链接作为线索地址，这样能和原帖、仓库去重。`test-discover.ps1` 新增用例，先红后绿，29/29 通过。真实运行一次：2 天窗口 16 条，16 条都换成了原始链接。注意它的 RSS 只发压缩内容：pwsh 7 正常，Windows PowerShell 5.1 可能会被拒（406），Feeds 是逐个尽力而为，单个源失败不影响其他源。
- **xfeed、X榜单：保留为手动渠道，不进脚本。** 这两个是 X 源里分数最高的（Sonnet 0.88，0 分条数也最少），pinky 和 SDLC 文章都来自它们。但程序访问被 Cloudflare 挡住；两站的 MCP 共用一套密钥，要注册账号，属于需要用户同意的事。做法：每天用内置浏览器打开 xfeed「最近热门」和 X榜单 AI 栏各看一遍，写进 [SOURCES](../../SOURCES.md)。
- **SoPilot、XHunt、推楼1号：丢弃。** SoPilot 两家都是 7/8 零分，AI 分类里混着币圈和带货；XHunt 的 AI 标签也偏币圈和八卦；推楼1号首页没有 AI 筛选。
- **HN 的 x.com 入口：降级。** 7 天只有 2 条帖子，量太少，不再当作接触 X 的主要办法。

## 局限

- 每个来源只有 8 条，差 1 条就差 0.12 分。只有“SoPilot 最差”“对照组最好”两家意见一致且差距明显；xfeed 和 X榜单 之间的先后不可靠。
- 各站时间窗不一致：AIHOT 是 12-04 以后，SoPilot 7 天，其余是当前快照（12–48 小时）。
- 两位评委都是 Claude 家族。等 agy 恢复后，用同一份 [prompt.md](prompt.md) 补评即可：结果写到 `agy/triage.json`，`score.py` 会自动读入。
- 只评了单条质量，没有评独占性（会不会和别的来源重复）。这一点等 AIHOT 跑满 3 天后，看它在 `merged.json` 里有多少条是只有它一家看到的。

## 顺带发现：agy 所在地区被拒

2026-12-06 下午，`agy -p` 每次都返回 `FAILED_PRECONDITION (code 400): User location is not supported for the API use.`，0 token。手动复现也一样。但 `agy -p /usage` 能读出额度，所以 `quota.ps1` 仍报 `usable=True`、5 小时额度 99%。心跳按额度挑 agent，今天两次都挑中 agy、两次都 `exit 4`，当天日报因此卡住。这个问题本身可能和网络出口有关，需要用户看；心跳在 agent 自身报错后应该换人，这一点作为下一题处理。

## 撤回

`git revert` 本次提交即可：feeds.json 去掉 AIHOT 一行，discover.ps1 的 `linkFrom` 分支和对应测试一并撤回。

## 第二轮：同一时间窗的往日内容对比（同日稍后）

用户要求读取这些站过去几天收集的内容，和我们同期采到的东西比质量。

- **窗口**：UTC 2026-12-01 13:38 到 12-06 04:04，正好是 `runs/2026-12-04`、`12-05`、`12-06` 三份 `merged.json` 合起来覆盖的范围（三天采样都从同一个起点开始）。
- **能拿到往日内容的**：AIHOT 开放 API 翻页，窗口内精选 69 条（[aihot-window.json](history/aihot-window.json)）；xfeed 的 `/feed.xml` **程序可以直接读**（首页挡程序，RSS 不挡），最近 30 条，都落在 12-03 到 12-05（[xfeed-feed.xml](history/xfeed-feed.xml)）；X榜单 的「X 日报」有往期存档，但内容是账号曝光和涨粉战报，不是 AI 内容，不纳入比较；SoPilot、XHunt、推楼1号 上一轮已丢弃。我方取三天各自账本未见过的前 12 条（日报实际取材的那一段），去重后 28 条。
- **重合**（[overlap.py](history/overlap.py)，按仓库、论文、帖子 id 或域名加路径比对；同一件事换了链接就认不出来，所以是下限）：AIHOT 69 条里我们三天的采样只见过 9 条（6 条来自 Feeds 的官方博客），**进过我们前 12 的 0 条**；xfeed 30 条我们一条都没见过；AIHOT 和 xfeed 之间重合 0；我们的前 12 也不在它们两家里。三家基本互不重叠。
- **盲评**：每边抽 15 条，种子 1207，提示词和上一轮相同（[history/prompt.md](history/prompt.md)），评委 Opus 5.5（dispatch）和 Sonnet 子 agent。计分：`python3 -I experiments/x-sources-1206/history/score.py`。

| 来源 | 抽样 | Opus 均分 / 2 分 / 0 分 | Sonnet 均分 / 2 分 / 0 分 | 两家都 ≥1 | 两家都 2 |
| --- | ---: | --- | --- | ---: | ---: |
| 现有流程前 12 | 15 | 0.80 / 1 / 4 | 1.00 / 2 / 2 | 11 | 1 |
| AIHOT 精选 | 15 | 1.07 / 3 / 2 | 1.07 / 4 / 3 | 12 | 3 |
| xfeed RSS | 15 | 0.60 / 2 / 8 | 0.53 / 0 / 7 | 7 | 0 |

两家完全一致 37/45，相反意见 0 条。

**两家都给 2 分**的 4 条里，AIHOT 占 3 条：Anthropic DevRel 介绍的 tool search（bm25/regex）加 `defer_loading`，据称能省 85% 以上的工具定义 token；Claude Code 技能 `SKILL.md` 里写 `` !`命令` ``，加载前先执行（可以让本项目技能预先注入额度或 git 状态）；Comfy Agent 进入 ComfyUI Desktop。另一条是我们自己的 `google/elephant-goldfish-model`。AIHOT 这 3 条，再加上 Sonnet 给 2 分的 OpenRouter token 实测成本文章，**我们的采样都没有采到过**。

### 第二轮结论

- **AIHOT 的完整精选比上一轮的抽样表现更好**，均分略高于我们的前 12，而且高分条目我们都没有。12 月 6 日把它接进 Feeds 是对的。它进的是采样池，能不能进日报取材的前 12 还要看 `merge-leads` 的排序，3 天后按第 15 条复查。
- **xfeed：RSS 能读，但不接。** 它的 RSS 偏“高收藏的提示词、玩法、变现”，均分最低，8/15 和 7/15 是零分。上一轮首页「最近热门」得分高，可能因为首页和 RSS 选材不同，也可能只是 8 条的抽样波动。保持手动渠道。
- 两轮都是每边 8 到 15 条，评委都是 Claude 家族，差距只有零点几分，结论按“方向”看，不按名次看。

## 跨厂商补评：agy 恢复后补跑两轮（2026-12-06 稍晚）

同日稍晚 `agy -p` 在本机恢复正常（`rc=0`，不再报地区限制），按原计划用同一份 `prompt.md` 与 `history/prompt.md` 经 `dispatch.ps1 -Agent agy -Kind judge`（low 档，159s + 229s）补完两轮跨厂商独立评委：

- **第一轮（58 条）**：agy 与 Opus 一致 39/58（67.2%）、与 Sonnet 一致 37/58（63.8%），**相反意见（0 对 2）均为 0 条**。均分：现有流程前 12 **1.50**（5 条 2 分 / 1 条 0 分）仍居首；xfeed hot **1.00**、X榜单 AI 12h **0.88** 仍为 X 源最高；AIHOT **0.62**；SoPilot **0.00**（8/8 零分）、XHunt **0.12**（7/8 零分）垫底。
- **第二轮（45 条）**：agy 与 Opus、Sonnet 均一致 32/45（71.1%），相反意见各仅 1 条（`H12`，agy 追查到 nihui 开源原作给 2 分，Claude 家族按原帖第三方下载站给 0 分）。均分：AIHOT **1.20**（4 条 2 分 / 1 条 0 分）仍居首，现有流程前 12 **1.00**（3 / 3），xfeed RSS **0.53**（3 / 10）仍最低。
- **跨厂商复核结论**：原两轮「保留现有流程 + AIHOT 接进 Feeds + xfeed/X榜单手动 + 其余丢弃」的决定全部成立，没有因单一厂商评委产生偏差。
