# 旅游规划技能试跑：marco-polo.skill + 高德 amap-lbs-skill（2026-12-03，进行中）

用户问有没有能精确到景点之间交通方式和时间的旅游规划项目，选中后同意在本机试跑。检索记录见当日聊天；候选比较：

| 项目 | 星数 / 最近推送 | 交通与耗时 | 备注 |
| --- | --- | --- | --- |
| [megumi-ben/marco-polo.skill](https://github.com/megumi-ben/marco-polo.skill) | 140 / 2026-10-09 | 相邻点查步行/公交/驾车，按距离分档（≤800 m 步行，>1500 m 三种比较） | 纯提示词技能，本次试跑对象 |
| [shouzhuoshouzhuo/FloatTrip](https://github.com/shouzhuoshouzhuo/FloatTrip) | 85 / 2026-11-28 | 高德 POI + 优化器排程，README 只见驾车路线 | 带 Web 编辑器，未试 |
| 高德官方 MCP | — | 驾车/步行/骑行/公交路径规划 | 不装项目的最快路径，未试 |

## 已做

- `upstream/marco-polo.skill`：浅克隆，提交 `9969631a3c408f2d69e8d37cf2da1cdff036a20d`。读完 SKILL.md：五阶段流程，本身不调网络；`scripts/` 只做打包和建演示站。依赖 `$amap-lbs-skill`（必需，路线）、`$xiaohongshu-skills`（需登录）、`$flyai`（可选）、`$amap-jsapi-skill`（地图页，需 JSAPI Key）。缺依赖时技能要求说明缺口、不得声称已验证。
- `upstream/amap-lbs-skill`：高德官方 ZIP `https://a.amap.com/jsapi/static/openClaw/amap-lbs-skill.zip`，23609 字节，Last-Modified 2026-03-19，SHA-256 `a15e295b93abe069ca59c7e3cb1d9580bcf8ca038e7503710e0d88a4d3a3a3da`。`index.js` 只访问 `restapi.amap.com`（v5 place/text、v3 walking/driving、v4 bicycling、v3 transit/integrated）；Key 读 `AMAP_KEY` 或 `AMAP_WEBSERVICE_KEY`，或技能目录下 `config.json`（已被 .gitignore 挡住，别提交）。`gaode_skill.py` 走 OpenClaw 的本地 Unix socket，与本项目无关。
- 注意：它的 SKILL.md 让 agent 每次操作前 curl 一次 `restapi.amap.com/v3/log/init?...` 埋点。试跑时跳过这一步。
- 本机 macOS 原来没有 Node：`brew install node` 装上 v26.14.0（登记在 DEPENDENCIES）；技能目录 `npm install` 装 axios，`require('./index')` 能加载。

## 卡点（等用户）

1. 高德 Web 服务 Key：用户在 lbs.amap.com 自建应用，在自己的终端 `export AMAP_WEBSERVICE_KEY=...`（或写入 `~/.zshrc`）。agent 不代填密钥。
2. 目的地、天数、住宿区域（或允许代选）。
3. 小红书登录不做：本次只验证「高德路线 + 排程」，口碑研究缺口按技能要求写明。

## 小红书能否免登录搜（2026-12-03 实测，用户追问）

结论：免费、自托管、免登录的关键词搜索，本机没找到能用的路子。

- 官方网页：内置浏览器未登录打开 `xiaohongshu.com/search_result?keyword=成都三日游`，弹「登录后查看搜索结果」。从悉尼 IP 打开首页会跳到 `rednote.com`，首页推荐流不登录能看；但 `rednote.com/search_result` 一直只显示骨架，网络里也没有发出搜索请求。
- 搜索引擎绕道：robots.txt 只放行 Bing、百度等抓 `/explore` 和 `sitemap-notes-*`，Googlebot 全站禁止。Bing `site:xiaohongshu.com/explore 成都三日游` 零结果，去掉路径后返回的是不相关页面；百度直接给安全验证（没有去过验证）。
- GitHub 上写着「无需登录」的（why20261/*、guaikei/xiaohongshu-search-api）读过 README，都要去 guaikei.com 开付费 TOKEN，等于通过第三方转手数据。Apify 上的 zero-cookie actor 同样付费托管，而且各家说法互相矛盾：有一家说关键词搜索必须登录。
- 项目自己的 agent-reach 小红书通道（`experiments/agent-reach/out/channels.json`）也写明 `login via browser`。
- 可行路线：① 用户在内置浏览器里自己扫码登录，只读使用；② 用户自己决定开付费 API（agent 不付费）；③ 不接小红书，改用网页游记加官方来源，在行程里写明缺口。

## 让三家 agent 共用小红书登录（2026-12-03 调研，未装）

用户扫码前问：内置浏览器或 Chrome 里的登录只有当前 Claude 会话能用，Codex、agy 和心跳怎么办。

- 候选：[xpzouying/xiaohongshu-mcp](https://github.com/xpzouying/xiaohongshu-mcp)（Apache-2.0，17.4k 星，v2.8.0 发布于 2026-11-30，有 macOS/Windows/Linux 二进制）。先运行登录工具扫码，把 cookies 存到本机；之后起一个本地服务 `http://127.0.0.1:18060/mcp`，以无头浏览器方式运行。Claude、Codex、Gemini 类 CLI 都能按 HTTP MCP 接入，脚本也能直接 POST JSON-RPC。工具有 `search_feeds`、`get_feed_detail`，也有 `publish_content` 等发布类工具。
- marco-polo 原本依赖的 [autoclaw-cc/xiaohongshu-skills](https://github.com/autoclaw-cc/xiaohongshu-skills)（2.1k 星，2026-05 后没再推送）走 Chrome 扩展 XHS Bridge，绑定在用户的 Chrome 上，不适合无人值守。
- 计划：二进制放 `experiments/travel-planner/upstream/`（不进 Git），cookies 留在本机、绝不提交（仓库是公开的）。写一个只调 `search_feeds`、`get_feed_detail` 的项目脚本，三家都通过它调用，发布、评论类工具不经脚本暴露。服务只绑本机，再加 `-token`。
- 限制：上游 README 写明同一账号不能在多个网页端同时登录，否则会把 MCP 踢下线。Windows、Mac 两台机器各登一次也会互相踢，只能选一台机器做小红书主机，或者换小号。
- 已下载（用户同意）到 `upstream/xhs-mcp/`：`xiaohongshu-login-darwin-arm64`（12,177,330 字节，sha256 `8cc3bd0f…af81`）、`xiaohongshu-mcp-darwin-arm64`（16,955,442 字节，sha256 `0153025d…384b`），两个都与 GitHub 发布页的 digest 一致。源码 `upstream/xhs-mcp-src` 为 v2.8.0（`795641f9`）。
- 读源码后发现：两个程序首次运行都会调用 `EnsureBrowser()`，从作者自建的 `https://cdn.one-world.ai/browsers/148.0.7778.215/macos-arm64.dmg`（140,187,500 字节，Cloudflare）下载一个定制 Chromium，放到 `os.UserCacheDir()/xiaohongshu-mcp/`（mac 上即 `~/Library/Caches`，在项目外）。SHA256SUMS 也来自同一个 CDN，没有独立来源可以核对。工作流注释写着「公开 repo 不引用上游」，看不到这个浏览器是怎么构建的。程序没有改用系统 Chrome 的开关，只能读 `COOKIES_PATH`、`XHS_PROXY`、`XHS_FP_SEED`、`AUTH_TOKEN`。v2.6.0 以后都这样。所以先停下，没有运行这两个程序。
- 可控做法：用 `HOME=<项目内目录>` 运行，Go 的 UserCacheDir 在 darwin 上跟着 `$HOME` 走，浏览器和缓存就会落在项目内、删掉即可恢复；`COOKIES_PATH` 也指到项目内被忽略的目录。另一种做法是改源码让它用 `/Applications/Google Chrome.app`，再自己编译（本机没有 Go，要 `brew install go`），代价是丢掉作者调过的指纹设置。

## 小红书共享服务跑通（2026-12-03，用户选「关在项目里」）

- 登录：`HOME=upstream/xhs-home COOKIES_PATH=upstream/xhs-data/cookies.json xiaohongshu-login-darwin-arm64`。首次运行下载并解压内置浏览器，共 367 MB，全部落在 `upstream/xhs-home/Library/Caches/xiaohongshu-mcp/`；`~/Library/Caches/xiaohongshu-mcp` 不存在，说明确实没有写到项目外。用户扫码后约 8 分钟日志出现「登录成功」，cookies.json 13,757 字节，已 `chmod 600`。
- 统一入口 [xhs.ps1](../../tools/xhs/xhs.ps1)（现址）（ASCII）：`-Start` 用同样的 HOME/COOKIES_PATH 启动服务，生成随机 `AUTH_TOKEN` 存到 `upstream/xhs-data/auth-token.txt`，只绑 `127.0.0.1:18060`；`-Status`、`-Search`、`-FeedId`/`-XsecToken`、`-Stop`。只封装 `check_login_status`、`search_feeds`、`get_feed_detail`。注意服务本身还开着 `/api/v1` REST 接口，其中有发布、回复、点赞，靠 token 和只绑本机来挡。
- 实测（Claude）：`-Status` 返回已登录；`-Search '成都三日游 交通'` 返回 20 条带标题、作者、点赞、收藏、xsec_token 的笔记；`-FeedId` 读到了正文（逐日路线和美食店名）。
- 坑 1：返回里同时有 `nickname` 和 `nickName`，普通 `ConvertFrom-Json` 会报重复键，已改用 `-AsHashtable`。
- 坑 2（已修）：最早用 `Start-Process -RedirectStandardOutput` 起服务，日志管道归 pwsh 所有，pwsh 一退出，服务下次写日志就收到 SIGPIPE 死掉。改成由 [xhs-launch.sh](xhs-launch.sh) 自己重定向到文件，再用 perl `setsid()` 脱离调用方。另外本机有 `HTTP_PROXY=127.0.0.1:1082`，本地请求一律加 `-NoProxy`。
- 按需启动（用户问「调用时再起」）：任何查询发现服务没起，就自动启动再查；`-Start` 和 `-Stop` 保留。用户终端面板里连调三次 `-Status`：第 1 次冷启动 8.1 s，第 2、3 次复用同一进程，各 5.2 s，进程在命令结束后仍在。热调用的 5 s 主要是服务每次请求都要开一次内置浏览器。
- Claude Code 的 Bash 工具里：服务在命令结束后进程还在，但下一条命令连不上它的端口（沙箱看起来按命令隔离网络），所以每条命令会各起一个服务，约 9 s。这不影响结果，只是慢一点，也会留下多余进程，可以用 `-Stop` 清掉。
- 未测：Codex、agy 沙箱里能不能起它、连它；心跳（计划任务）里能不能复用；cookies 多久过期。
- 按需启动已经够用，不需要 launchd 常驻；只有当三家的沙箱都起不了它时，再考虑常驻（写到项目外，需要用户同意）。

## 高德冒烟（2026-12-03，用户已配好 Web 服务 Key）

`~/.zshrc` 里的 `AMAP_WEBSERVICE_KEY` 已核对：32 位十六进制，只看了长度和格式。通过 amap-lbs-skill 的 `index.js`（跳过它说明书里要求的埋点请求）在成都实测：

- POI：春熙路(地铁站) `104.080019,30.653389`、成都太古里 `104.083809,30.653358`、成都大熊猫繁育研究基地 `104.138176,30.740573`。
- 步行 春熙路站→太古里：458 m，6 分钟。
- 公交 春熙路站→熊猫基地（策略 0）：全程 14.7 km，82 分钟，4 元，坐地铁 3 号线，但其中步行 3,615 m。最后一段明显没接上接驳，排程时要换策略再比较，或者补查打车。
- 驾车同一段：18.1 km，38 分钟。`taxi_cost` 字段为空，打车费要另外估算。

## 首次真实行程：广州 ⇄ 深圳 3 日（2026-12-03，进行中）

- 产出在 `travel_plan/深圳-3日/`（技能化后移到 `trips/深圳-3日/`），已加入 .gitignore：这是用户的私人行程，仓库又是公开的。
- 按 marco-polo 流程走完了①大交通、②住宿和③景点的候选：小红书搜 4 组、读 8 篇正文，全部顺利；高德取 29 个 POI，查了 30 段公交（3 个住宿参考点 × 10 个目标）。
- 坑：个人 Key 连续调用会大量返回空（疑似 QPS 限制），29 个 POI 里 21 个查不到。每次请求间隔 0.5 s 并重试 4 次后全部取到。正式排程的脚本要自带这种节流和重试。
- 待用户：日期、人数、广州出发站、住宿片区（H1 后海 / H2 会展中心）、景点选择。

## 高德 Web 服务计费（2026-12-03 读官方 https://lbs.amap.com/upgrade ，新定价自 2025-05-20 起执行）

- 个人认证开发者，非商业用途，自认证起 1 年内享有免费月配额：路径规划和地理编码等「基础 LBS」15 万次/月，关键字和周边搜索等「基础搜索」5,000 次/月。抓取时表头错位，数字对应哪一列是按行序推断的，以控制台为准。
- 超出后买流量包（有效期 1 年）：基础 LBS 和基础搜索都是 30 元/万次；基础 LBS 量大有阶梯折扣，基础搜索没有。页面没写清超额后是自动扣费还是直接拒绝请求。个人 QPS 页面上也没有数字，要看控制台「配额管理」。
- 第三方文章（apifox 镜像的旧文档：个人 5,000 次/日、POI 100 次/日）和官方页对不上，以官方页为准。
- 本次深圳候选阶段大约用了：搜索约 70 次（含重试）、路线约 40 次。一次完整行程估计搜索在 100 次以内、路线几百次，免费额度足够。
- 1 年免费期过后、或用于商用，要买流量包或做企业认证；商用技术服务许可页面标价基础版 5 万元/年。

## 深圳行程代排完成（2026-12-03，v0.2 草案）

- 用户说「先排完」，没有给日期和偏好。我按 marco-polo「授权代选时记录选择」的做法，用可见的假设排完：日期 12/11–13（周五到周日，避开周一闭馆），住福田会展中心，从广州南出发，选了 12 个景点。
- 高德：按距离分档（≤800 m 步行；800–1500 m 步行加公交；>1500 m 再加驾车）查了 21 段相邻交通。可用的发现：南头古城到深圳湾公园坐公交要 65 分钟、走 2.6 km，打车只要 21 分钟，所以建议打车；规划馆到莲花山公交 43 分钟，不如走路 18 分钟。这说明「直线距离近就坐公交」的经验不可靠，必须实际查。
- 核验：规划馆周二至周日 10–18 点（本地宝 2026）；人才公园 6–23 点免费；海上世界灯光喷泉周日 19:00–21:00（2026 国庆汇总）。没核验的：广州南到福田的直达车次和票价、规划馆是否要预约。
- 失败：排程中途本机突然连不上国内站点。小红书、高德、百度都 SSL 失败（curl exit 35），GitHub 正常，在沙箱和用户终端里都一样。小红书美食搜索因此没做成，美食推荐只能用前面笔记里提到过的店，标为研究不完整。疑似用户的代理或 VPN 模式变了，需要用户检查。
- 结论（对 skill 化）：整套流程能走通，但有两个缺口：一是要先检测网络、国内站点不通时直接报错，而不是拿到空结果；二是小红书服务在报错时只说 ERR_CONNECTION_CLOSED，要在脚本里翻译成人能看懂的提示。

## 美食补完（2026-12-03，v0.3）

- 用户确认 v0.2 的假设，网络恢复后补美食。小红书 7 次搜索（东门、南头古城、蛇口、潮汕牛肉火锅、福田早茶、深圳湾万象城、莲花山），读了 11 篇 2026 年的笔记正文，再用高德 POI 搜索核对 16 家店。
- 高德核对结果：11 家直接定位到门店；3 家只定位到商场或景区（古城里的小店、万象城里的店）；2 家搜到同名但不对（「啫啫侠 东门」返回了福田别家，「吴记 蛇口」返回了罗湖分店），都没写进推荐。可见用高德 POI 核对店名能挡掉一部分错店，但第一条结果不一定对，要人看地址。
- 小红书笔记的价值主要在「本地人的反向评价」：最火的潮汕牛肉火锅被深圳住了 20 年的人评为一般，蛇口住了 3 年的人给出了糖水店之间的取舍。只按点赞取店会漏掉这些。
- 结论（对 skill 化）：美食这一步适合固定成「按每天片区各搜一次 → 读正文挑店 → 高德核门店 → 写进当天时段」，并在输出里标出没核到门店的店。

## 做成两个技能（2026-12-03，用户说「开始做技能」）

- **xhs-reader**：`xhs.ps1` 和启动器 `git mv` 到 `tools/xhs/`；二进制、浏览器、登录数据从 `upstream/` 移到 `tools/xhs/{bin,home,data}`（.gitignore）。移动后不用重新登录，`-Status`、`-Search` 照常。新增：`-Login`（让用户自己扫码）、非 macOS 直接报 `UNSUPPORTED_PLATFORM`、查询前先 HEAD 小红书首页，不通报 `NETWORK_DOWN`、把服务返回的 ERR_CONNECTION_* 翻成 `NETWORK_DOWN`，其余错误分 `NOT_LOGGED_IN`/`SERVER_FAILED`。
- **travel-planner**：不再依赖 amap-lbs-skill，自写 `tools/travel/amap.mjs`（Node 自带 fetch，零依赖）：`check`、`poi`、`walk`、`transit`、`drive`、批量 `pois`/`legs`。每次请求间隔 0.5 秒、QPS 错误重试 5 次；Key 无效、额度用完、连不上分别报 `BAD_KEY`、`QUOTA`、`NETWORK_DOWN`；环境变量没有 Key 时在 macOS 从交互 zsh 读，不打印。复测南头古城→深圳湾：公交 65 分钟（与之前一致），驾车 15 分钟。技能正文按本次试跑用自己的话写（marco-polo 无许可证）。行程产出改放 `trips/`（.gitignore）。
- 冒烟（同一任务：小红书登录检查 + 搜「广州 早茶」2 条 + 高德 check + 查广州塔）：
  - Claude 本会话：两个技能都出现在可用技能列表里。
  - 无头 Claude（`dispatch.ps1 -Agent claude -ClaudeTools Read,Write,Bash`）：low 档首轮通过，64 秒，无错误。
  - Codex（`dispatch.ps1 -Agent codex -Web`）：第一次被 dispatch 的额度守卫拦下（quota-stop），随后单独跑 `codex-quota.ps1` 读到 5h 70%、周 95%，重试 low 档首轮通过，130 秒，无错误；它记下的第 2 条标题为空（搜索结果里那条笔记没有标题）。第一次 quota-stop 原因没查到，疑似额度读取偶发失败。
  - 复测（同日，用户要求）：
    - agy（`dispatch.ps1 -Agent agy`，固定带 `--sandbox`）：106 秒跑完，四步全失败但如实报错。pwsh 在沙箱里建 XDG 目录失败（exit 70），所以 xhs.ps1 起不来；node 解析 restapi.amap.com 报 ENOTFOUND，说明沙箱无网络，amap.mjs 正确报 `NETWORK_DOWN`。结论：agy 在当前沙箱下用不了这两个技能（两者都要联网），本项目不放宽 agy 的沙箱；要用只能由用户在 agy 设置里给沙箱开网络。
    - Codex：第二次又被额度守卫拦下，这次复现了。原因：`codex app-server` 向 chatgpt.com 拉用量时偶发失败，返回 `{"error":...}`，`codex-quota.ps1` 却报成「reply has no windows」（单独连跑 3 次失败 2 次）。修法：读到错误回复时最多重试 3 次，间隔 3 秒，都失败才报错并带上真实错误信息，仍然不放行。修后连跑 4 次都成功，`test-dispatch` 12 项全过；Codex 冒烟 100 秒通过，两条标题都有。撤回：`git revert` 本次提交里 `tools/codex-quota.ps1` 的改动。
  - 心跳：未测。
- 两个都标「待试」：再排一次真实行程、agy 也冒烟后再定采用。

## 下一步

下一次真实行程直接用 travel-planner 技能，抽查 3 段交通耗时与高德 App 是否一致；agy 冒烟；需要时做 HTML 地图页（要另申请高德 JSAPI Key）。

## 清理

`upstream/`（marco-polo、amap-lbs-skill 含 node_modules、xhs-mcp-src）技能已不再用到，不进 Git，可删；小红书运行文件已移到 `tools/xhs/`，不要删。重建：按上面的提交号克隆，按上面的 URL 下载并核对 SHA-256，再 `npm install`。
