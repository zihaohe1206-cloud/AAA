# 来源笔记

| 来源 | 适合回答的问题 | 本轮如何发现或使用 |
| --- | --- | --- |
| [skills.sh](https://skills.sh/) | 同一任务有哪些技能？ | 由本机 find-skills 引入，从榜单发现 HyperFrames。继续查作者仓库。 |
| [Remotion 的 agent 教程](https://www.remotion.dev/docs/ai/coding-agents) | 作者演示了哪些可复现的步骤？ | 由视频技能线索追到官方教程，再沿教程追到视频演示和专门技能。 |
| [Agent Skills](https://agentskills.io/home) | 不同 agent 怎样发现同一个技能？ | 从 Remotion 官方文档的引用发现。规范中的 description 启发了本地检索实验。 |
| [Microsoft Learn · PowerShell](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/sort-object?view=powershell-7.2) | 哪些采样参数在旧版 PowerShell 里可用？ | 11 月 25 日由采样报错查到命令参考，也从 PSScriptAnalyzer 仓库跟到规则表。旧版本链接可能跳到新版，须核对参数引入时间及本机命令。 |
| [GitHub](https://github.com/) | 上游究竟改了什么？ | 通过文件提交和固定版本核对本机内容，也可反查贡献者的独立项目。 |
| [抖音](https://www.douyin.com/) | 中文创作者如何操作、使用哪套提示词？ | 从已发现的作品追作者和被引用的创作者，或用新线索搜具体作品。注明索引文案、页面正文或实际视频。单帖可用 [read-douyin](tools/read-douyin.ps1) 免登录读标题、作者、正文和图片地址（2026-11-29，Claude shell）；搜索页对无头浏览器返回「验证码中间页」，按规则不绕过，作者主页链接也不在页面链接里，所以仍没有可每日读取的抖音推荐流，只能拿到链接后读。 |
| [X 的 HN 投稿入口](https://news.ycombinator.com/from?site=x.com) | 其他开发者最近分享了哪些 X 作者或帖子？ | 12 月 6 日降级：7 天只有 2 条帖子，量太少（[盲评](experiments/x-sources-1206/RESULT.md)）。仍可顺手看；对具体 status 用 `api.fxtwitter.com/status/<id>` 免登录取正文和发帖时间（官方 oEmbed 需跟随 301）。 |
| [AIHOT](https://aihot.news/agent) | 过去一两天 X 和官方博客上有哪些值得看的 AI 消息？ | 12 月 6 日从希平的帖子读到，盲评后采用：匿名 REST/RSS/MCP，不要密钥，已作为 Feeds 的一项接入（`linkFrom: description` 取原帖链接）。网页本身禁程序读取，只用开放入口；RSS 只发压缩内容。 |
| [xfeed](https://xfeed.ai/?kind=hot)、[X榜单 AI 栏](https://xbangdan.com/posts/) | X 上的 AI 博主今天在讨论和发布什么？ | 12 月 6 日盲评里分数最高的 X 源（贡献了 pinky、Anthropic SDLC 文章）。curl 被 Cloudflare 挡住，MCP 要注册拿密钥，所以只做手动渠道：每天用内置浏览器各扫一遍。SoPilot、XHunt、推楼1号同轮丢弃（币圈和八卦多，或没有 AI 筛选）。 |
| [Hugging Face Daily Papers](https://huggingface.co/papers) | 哪些新方法公开了任务、数据或实现？ | 11 月 24 日找到 AutoPILOT，记录在本轮笔记。 |
| [Show HN](https://news.ycombinator.com/show)、[V2EX 分享发现](https://www.v2ex.com/go/share) | 开发者最近做出了什么，复现时遇到什么？ | 已打开的中英文社区入口。下轮用作者原帖、演示或仓库验证。 |
| [arXiv 提交日检索](https://arxiv.org/search/)、[YouTube 频道订阅](https://www.youtube.com/)、[X 限定域名的网页搜索](https://x.com/) | 有没有新实验、作者在演示什么、谁在转述什么？ | 11 月 25 日新开。arXiv 接口 `export.arxiv.org/api/query` 按提交日排序，一次查到多篇同题论文。X 用搜索限定域名找帖，再用 oEmbed 核对，追到过期指令论文。YouTube 只读到标题和简介，没有字幕；11 月 27 日起用 [read-video](tools/read-video.ps1) 取字幕或本地转写，`yt-dlp "ytsearch5:词"` 可免登录搜视频。 |
| [Lobsters](https://lobste.rs/t/ai)、[dev.to](https://dev.to/t/ai)、[GitHub 搜索](https://github.com/search)、[HF 模型榜](https://huggingface.co/models?pipeline_tag=text-to-video&sort=trending)、[Simon Willison](https://simonwillison.net/) | 有没有社区实验、新仓库、可本地跑的模型？ | 11 月 25 日接口均可读，各只看一轮。Bilibili 触发风控，Reddit、Bluesky、linux.do 未读到，见账本。11 月 27 日：B 站热门接口 `api.bilibili.com/x/web-interface/popular` 可读，Agent-Reach 的 bili-cli 能免登录搜索；字幕要登录，音频 CDN 返回 567。 |
| [follow-builders](https://github.com/zarazhangrui/follow-builders) 的 `feed-x.json`、`feed-podcasts.json` | 名单内作者在 X 或播客里原话说了什么？ | 11 月 26 日实测免登录可读，历史版本经 Git 提交取。盲评不如关键词搜索，只手动查，不进默认采样。名单和抓取由作者控制。 |

新增来源时写明从哪里读到、它回答了什么问题、最近一次有用线索。持续重复转载或失效的入口可以被替换。

## 当前可复用的发现入口

[发现脚本](tools/discover.ps1) 直接使用 [HN Search API](https://hn.algolia.com/api)、[HF Daily Papers](https://huggingface.co/papers) 和 [V2EX 创意作品](https://www.v2ex.com/go/create)。按源分别限量，输出时间、标题、原帖和可用的项目链接。HN 取窗口内的最新投稿；传 `-Interest` 时 HN 最多看窗口内 1000 条再按标题挑；HF 按入选时间筛选，同日沿用接口顺序；V2EX 能回看的范围取决于节点接口当前返回的列表。中断多日时应从网页归档或其他来源补读。抖音和 X 可独立轮换，不包含在这三个接口的条数里。

11 月 27 日起加 `-YouTube` 开关（需 yt-dlp）：每个兴趣词用 YouTube“今天/本周”筛选搜索，再取精确上传时间按窗口截取，约每条 2–3 秒，PowerShell 7 与 5.1 都能跑。首测 6 条里打开 2 条，都追到账本里没有的原始资料（Vercel agent-desktop 仓库；Cursor/Fireworks 安全事件复盘和 Codex Action 提示注入链）。标题党多，要靠简介链接和 read-video 读内容判断。YouTube 用独立的 `-YouTubeQuery`（默认 claude code、codex cli、AI agent skills、MCP server）：拿 `search` 这类单个前缀词去搜会混进家庭视频。

11 月 29 日起加 `-GitHubTrending` 开关：读 GitHub 官方趋势页的日、周、月三页（免登录 HTML），按「本期新增星数 / 期天数」去重和排序。依据：用户转来的三条抖音热榜帖子共 19 个仓库，现有采样事先一个都没采到；趋势月榜一页覆盖 10/19，周榜 1/19，日榜 0/19（[记录](experiments/github-trending/RESULT.md)）。趋势页是快照、没有历史，必须每天采样存分片。同日排除的替代：OSS Insight 趋势 API 官方标注自 2026-03 起数据不可用；Trendshift 首页内嵌 schema.org `ItemList`（当日总榜 25 条），同日接为 `-Trendshift`：第三条帖子的 5 个仓库 11 月都上过 Trendshift 日榜、却从没上过 GitHub 官方趋势页，三个榜单在回放意义上合计覆盖 19/19（[记录](experiments/trendshift-source/RESULT.md)）；没有按日期回看的页面，条款禁止再分发其 API 原始数据，自用不受影响；skills.sh 的 `/trending` 页内嵌 600 条 `initialSkills` JSON、robots 允许抓取页面（禁止 `/api/`），同日接为 `-SkillsTrending`：抖音视频里的安装量前 10 技能当天全部在前 61 名，按来源仓库去重后每仓库一条（标题带「+k more」）。榜上有跨账号刷量：7 个不同账号下都叫 `superpowers` 的仓库都推 ai-video-generation，去重挡不住；首日核实前 12 里 7 条 skills.sh 全是 0 分，merge-leads 给只在 skills.sh 出现的条目减 4（[记录](experiments/skills-trending/RESULT.md)、[核实](experiments/triage-1129/RESULT.md)）。

11 月 27 日另加 `-HNStories`（HN 普通帖关键词检索，points≥3）和 `-Reddit`（[Arctic Shift](https://arctic-shift.photon-reddit.com/) 公共归档，默认 LocalLLaMA、ClaudeAI、ChatGPTCoding、ClaudeCode；字段里不能写 permalink，否则 400；连发会被限流，脚本间隔 1 秒）。Reddit 早期试跑（按最新截取）7 天 700 条、86 秒，实际只覆盖最后一天；现行做法是每版块平分名额、版块内按赞取、最多 20 页，同一 7 天窗输出 84 条（四版块各 21）、约 120 秒，GigaChat 4（232 赞）没进该周 LocalLLaMA 前 21，按日窗口会进。

12 月 4 日「先宽收集、再语义评价」升级（[记录](experiments/open-discovery/RESULT.md)）：`discover.ps1` 新增 `-HNBroad`（无关键词限制的 HN 高互动流，默认 `points>=10`，2026-12-06 3 天复评后自 5 调高以砍去 45% 低分噪声，[复评](experiments/hnbroad-review-1206/RESULT.md)）、`-Lobsters`（`lobste.rs/t/ai.json`）、`-Feeds`（读取 [feeds.json](tools/feeds.json) 的 Atom/RSS 官方发布与工程博客，支持 CDATA 与常见 RFC-822 时区缩写，单源失败不阻断检查点）、`-V2EXWide`（补 `latest` 与 `programmer` 及正文摘要）、`-RedditWide`（补 `selftext` 摘要、默认扩到 `AI_Agents` 与 `GoogleGeminiAI`，按天缩放保留高赞 + 长文/外链混合帖）。合并后再跑 [triage-leads.ps1](tools/triage-leads.ps1) 对未见池做低档位无工具 JSON 批量语义粗分（0–5 分、ID 校验、防注入上报、分档轮询上限与跨平台实体自动提取），输出 `triaged.json`；无可用额度或 5.1 下自动退回规则分轨。

日常建议：`./tools/discover.ps1 -Since <上次截止> -Interest … -HNStories -HNBroad -Lobsters -Feeds -V2EXWide -RedditWide -YouTube -GitHubTrending -SkillsTrending -Trendshift -OutDir runs/<日>`，再 `./tools/merge-leads.ps1 -Dir runs/<日>` 和 `./tools/triage-leads.ps1 -Dir runs/<日>`，优先读 `triaged.json` 的 `top` 12 条（离线或为空时退回 `merged.json` 前 12 条）。
