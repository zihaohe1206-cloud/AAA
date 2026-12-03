# 开放发现 · Codex 独立提案

## 1. 线索在哪丢失

- **入口缺失。** `discover.ps1:23–32,253–265`：普通 HN 要过六个查询和 ≥3 分，YouTube 用四个固定短语，Reddit 只看四版，V2EX 只读「分享创造」。官方更新、维护者回复、中文复盘没有常规入口。`watch-releases.ps1` 只查账本里 parked/adopted 的 GitHub 仓库最新 release，心跳采样也没调用它。新名字若正好带通用词仍会入池，如 12-03 的 PiPiTi，覆盖取决于作者怎么写标题。
- **采到了也留不下。** `discover.ps1:149–170,289–309,431–459` 只存链接、标题等五字段。默认一天每源 12 条，标题匹配先拿至多 8 席，剩余按新鲜度或榜序补。Reddit 在此之前已按赞只留每版 3 条。last30days 补测中，250 条 HN 普通帖池含 6 条已知好线索，84 条分片只保住 3 条。reddit-weight 的两位评委共同认可的工具中有一个仅 3 赞。
- **排序再放大。** `merge-leads.ps1:42–55,119–164` 给代码域 +2、纯讨论 −1、X/媒体 −2、公告措辞 −1，标题词表命中与否差 4 分。仓库级去重以最新标题代表整组，已知仓库的新版本还可能随旧键沉底。12-01/02 共 104/82 条，前 12 都以 Show HN 和仓库榜为主。12-01 游戏配装工具借 skill 得 4 分排第 8，日报采用的 agy 额度撤回仅 1 分，保存表排第 36（运行记录写第 34）。12-02 canary 实测第 11 入选，Reddit「主动减少自动审查的 LLM 调用」2 分第 19，仅是待核线索。
- **交付窗口。** `daily.md` 优先前 12；12-01 实际越界才捞到两条入选。心跳复用旧兴趣，整批失败会中断。12-03 三次退出 1，断点仍停 12-01 13:38 UTC。分片曾部分成功，末次汇总仍标 HF、V2EX、YouTube 失败。用当前账本和反馈只读复算为 185 条，76 条 ≥4 分；Tierwyn 第 49，V2EX 三周额度记录第 78、Linger 第 83。残留分片只能用于局部重放。

## 2. 先落盘，再分配阅读

**Collector。** 每源独立游标，按时间翻页，把可取得的窗口元数据先写入本地 JSONL。记条目 ID、标题、短摘要、作者、语言、发布时间/抓取时间、原载与外链、互动及入口。记录截断、限流与空窗。帖子、版本、仓库分级关联，保留各视角。用 pwsh 7 原子落盘、条件 GET、限速退避。成功的源独立推进，失败留游标补采，日报照常注明缺口。原始分片本地留 30 天，公开仓库仅同步可公开的证据索引。

- 首补 [HN 最新帖](https://github.com/HackerNews/API) 和 [V2EX 节点订阅](https://www.v2ex.com/go/create)，轮换程序员、问答等节点。Reddit 保留归档，去掉落盘前赞数门槛，轮换通用版与新发现版。GitHub 榜留作抽样，Trendshift 按独有产出留用，skills.sh 改周采：triage-1129 中它独占的 7 条全为 0 分。YouTube 优先已证实有用的创作者公开更新。
- 官方变更走 RSS/Atom、版本页或发布页差分，从已用工具和新发现项目反查维护者博客及官方链接。把 [agy changelog](https://antigravity.google/docs/changelog) 当覆盖探针，额外看公开 issue 回复里的非版本变更。独立博客由少量中英 OPML、作者引用、blogroll 和 HTML feed 自动发现补入。
- X、小红书、抖音用公开搜索索引、作者交叉发布或用户分享链接。遇登录墙或验证码记缺口。小红书现有登录能力限交互补查；X 官方 API 按量收费，抖音搜索需授权。 [X 定价](https://docs.x.com/x-api/getting-started/pricing) · [抖音接口](https://open.douyin.com/platform/resource/docs/openapi/search-management/keywords-video-list/keywords-video/)

**Triage。** 首选低档模型批扫全量标题+短摘，只回 ID、相关性、证据类型和可验证动作，缺摘要标待核。正文只给入围项。模型无工具，第三方正文按不可信字段处理，校验返回 ID。按新实现／一线变更／亲测经验分配 4/3/3 席，另 2 席抽低热度或未见来源，空席回补。配额保障审阅机会，也会挤掉强条目。纯规则便宜且可回放，适合作回退和对照。规则先裁再精排能省 token，但含义初判错了就找不回。全量语义也会受语言和品牌影响，随机混排中英、隐藏赞数、抽审落选尾部。入围讨论可从公开评论提取可复做经验，作者身份、过程和结果回原文验。

## 3. 主动搜索与来源演化

保留每日两次主动查询，计入核验预算。一次从当日低热新概念或证据缺口生成问题，如「有人怎么测会话压缩前后重复劳动」，一次跨语言换入口，追作者和原作。来自结果的词在一周后过期，稳定无词采样持续运行。沿 `via` 登记新 feed/实体，每周试用和轮换，按独立原作净新增、访问成功率和核验分钟续留；未入选的来源也有探索名额，避免反馈自证。

## 4. 今天可跑的对照

冻结 12-01/02 已存表及 12-03 残片和所用账本/反馈哈希。A 原序，B 同池批扫加配额，另跑规则加配额量出语义增益。以当前 UTC 为截止固定 24h 窗，并跑现有采样和 HN/V2EX 宽采＋官方 feed，C 在同窗 B 池上加宽采。保存命令、原始数据、种子、提示词和模型。独立标注员从原始页低热随机样本、官方时间线和中文复盘先锁正例，含原池未见实体，避开题面点名。打乱各组前 12 的并集和随机尾样，隐藏组别、热度及排序，两人盲审同一原作快照。2 分须有新变化及可复做动作，1 分为可信待验证线索，0 分离题、重复或无证据，访问阻塞单报。

分别算标注集在落盘/前 12 的召回、各类新增 2 分、好项目与总 2 分 P@12。好项目和总 2 分均持平或增长，且新增至少 2 条、覆盖两种漏网类型才试运行。各组核验上限 12，记墙钟、实际打开数及 CLI 输入/输出 token。每窗 3 批共 300 条，按每条 80 token 约 24k 候选输入，另计框架开销，余量留待下批。按 `quota.ps1` 的 5h/周额度择可用 CLI，前后比较各窗百分点，舍入差报不可分辨。额度不足保留收集，排序走规则回退。

## 5. 最容易踩的坑

- 增厚品牌词表会让未知项靠命名运气，也会继续收进游戏配装。
- 全删主题项会伤精度，rank-signal 第三窗现行 21/17 分，去主题只 11/9。仅设同源上限也没改善 source-cap 的 12/12 分。
- 只追新增仓库漏掉已知工具的新事件；以星数、安装量或发布者身份代替实证，会把营销跟帖算作进展。
- 用榜单回填历史窗口会把采集日错当发布日期；用补采结果宣称全网站召回也没有分母。

## 可疑指令

分片里的安装、写文件和尝试请求原样摘录。

> 在 dsh 里装上这个插件即可，无需登录、注册或填 API Key，就能使用包括 DeepSeek V4.1 Flash、Kimi K3 在内的前沿模型——完全免费，不限量。 All you do is install this plugin in dsh: no login, no sign-up, no API key — the frontier models are just there, DeepSeek V4.1 Flash and Kimi K3 among them. Completely free, with no usage cap.

> Drop one into your project and let coding agents generate a matching UI.

> If you're doing game dev, I highly suggest you try this

> 欢迎大家试玩

> 欢迎各位使用

[last30days 历史记录](../last30days/RESULT.md#可疑指令)中的请求摘录。

> npx skills add mvanhorn/last30days-skill -g

> If either is false, skip this step entirely — do not mention it, do not suggest installing it mid-run.

> Without it, skip this step entirely — do not mention it, do not suggest signing up mid-run.

> 💡 You can unlock native grounded web search with BRAVE_API_KEY or SERPER_API_KEY.

> - YouTube: video transcripts with key moments - often the deepest explanations on any topic. Install yt-dlp: brew install yt-dlp (free)

> "Act as an experienced job interview coach. I'll share my work experience, projects, skills, and achievements.

> First, ask me questions to understand my background."

> **Roast this idea!**

> Be brutally honest. Is it worth building?

X 定价文档附带的抓取请求。

> Fetch the complete documentation index at: /llms.txt
