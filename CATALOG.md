# 能力与推荐

首轮核对 2026-11-24，最近更新 2026-12-02。磁盘库存可用 `./tools/inventory.ps1` 随时重建，下表追踪已做过取舍的项目。[首轮依据](runs/2026-11-24.md)

| 能力 | 当前决定 | 本地状态与理由 | 何时重审 |
| --- | --- | --- | --- |
| 发现公开技能 · find-skills | 保留个人现有版本 | 位于 `~/.codex/skills/find-skills`，入口内容与所查上游版本一致。本轮已沿其推荐的目录找到视频工具。 | 上游入口变化，或当前方法持续漏掉合适工具。 |
| 本地生图 · [local-image-gen](.agents/skills/local-image-gen/SKILL.md) | 采用项目技能（Z-Image Turbo nvfp4，经用户的便携 ComfyUI 0.45 无界面驱动） | 2026-11-27 实测：1024² 图约 3.6 秒，2K 精修约 20 秒，中文招牌 16/16 写对。双盲 96 对（Codex + Claude）：agent 扩写提示词胜短句 14:2 和 15:1，是最大的杠杆；2K 精修胜纯 ESRGAN 12:4 和 10:5；nvfp4/bf16、两种采样器都打平；FLUX.2 klein 4B 打平但写不了中文。模型约 12 GB（`--all` 时 31 GB）在 `tools/image/base`，不进 Git。Codex 冒烟通过（沙箱里 pwsh 起不来，用 5.1 启动；中文纸条写对）。无头 Claude 冒烟通过（3 只狗、"PICNIC DAY" 都对，含 2K 精修，0.68 美元）。[实测记录](experiments/image-gen/RESULT.md) | 用户在 Hugging Face 接受 FLUX.3 klein 许可后（自带 9B 扩写器），用同一套盲评复测；或 ComfyUI 大版本升级。 |
| 搜寻本机已有能力 | 采用项目脚本 | `tools/inventory.ps1` 同时搜索名称和描述，支持多个同义词。11 月 25 日补扫 Claude 目录，多找回 14 个技能。不做自动翻译，中文任务仍要带英文词：11 月 27 日的盲测里纯中文查询 0/12，agent 自写中英文词 9/12；加整词去词尾后 10/12（[记录](experiments/inventory-zh/RESULT.md)）。查询里没有英文词时会提示。 | 出现已知技能漏检、多语言查询不匹配或新增安装位置。 |
| 日报发布验证 · [verify-report-publication](.agents/skills/verify-report-publication/SKILL.md) | 采用项目技能 | 2026-11-27 由 Codex 照 pstack 的 create-formal-verification-skill（cursor/plugins @ b7b93c36）生成：枚举 25 种桌面和归档状态，真跑发布脚本副本，逐字节比对。5.1 和 7 都是 0 失败；三种独立破坏（去归档核对、去新期守卫、跳过归档复制）分别有 4、18、10 次失败。Codex 冒烟、Claude 冒烟（直接执行脚本）都通过。[实测记录](experiments/pstack-fv/RESULT.md) | 改 `tools/publish-report.ps1` 后没有重跑；或者装了 Java，可以换成真正的模型检查。 |
| 验证与代码同步 · [maintain-formal-verification-skill](.agents/skills/maintain-formal-verification-skill/SKILL.md) | 采用项目技能（pstack 原件，固定 b7b93c36） | 2026-11-27 实测：代码改了而验证没跟着改时，把验证拉回一致并给出结论。重构场景判为漂移（写回被沙箱拒绝，如实报告受阻），悄悄改坏的场景判为缺陷并点名提交，真实仓库判为仍同步。Codex 冒烟、Claude 冒烟都通过。[实测记录](experiments/pstack-fv/RESULT.md) | 不再有项目验证技能，或上游有实质更新。 |
| 改动影响审查 · [blast-radius](experiments/pstack-blast/skill/SKILL.md) | 试验件，按需派给 Codex | 2026-11-27 审 `07eab08`（发布脚本兼容 5.1），90 秒给出可运行的证明，在 5.1 下复跑 5/5 通过。顺带找出文件被锁时发布失败、重试可恢复的场景，这不是回归。它要求报告用 unslop 写，并引用了没装的 how、why、arena，所以没装进项目技能。[记录](experiments/pstack-blast/RESULT.md) | 需要经常审高风险改动时，再考虑装进项目技能，并去掉对 unslop 的依赖。 |
| 读视频内容 · [read-video](tools/read-video.ps1) | 采用项目脚本 | 2026-11-27 实测：YouTube 有可用字幕直接取（5 秒；指定 `-Lang` 时只试该语言族、人工优先，不指定时依次试人工、`*-orig`、媒体语言），没有可用字幕就用本地 whisper large-v3-turbo 转写（830 秒中文 21 秒，术语常错），`-Frames` 抽帧能看到屏幕上的提示词。B 站媒体 HTTP 567、抖音要 cookie，均未绕过（2026-11-29 复测 yt-dlp 2026.11.23 仍报 `Fresh cookies ... are needed`；Claude 内置浏览器免登录能打开抖音作品页，读到标题、简介和平台 AI 生成的章节要点，页面性能记录（`performance.getEntriesByType('resource')`）里有 zjcdn 的分轨音频地址（含 `media-audio`）；用 PowerShell 带 `Referer: https://www.douyin.com/` 直接下载，无需 cookie，5 分 16 秒得 7.6 MB 完整 AAC，本地 whisper 转写 14 秒，中文基本准确、英文术语常错（cloud ops=Claude Opus）。该地址带签名，会过期，要现开页面现取。尚未写进 read-video.ps1）。Claude 冒烟通过；Codex 沙箱 11-27 修权限后在 5.1 下用 `powershell.exe -File` 冒烟通过，字幕和 CUDA 转写都走通。[实验记录](runs/2026-11-27.md) | 某平台持续失败、转写质量误导结论，或出现同等免登录且更全的方案。 |
| 读抖音帖子 · [read-douyin](tools/read-douyin.ps1) | 采用项目脚本（2026-11-29） | 用本机 Chrome（无则 Edge）无头打开，agent-browser 0.45.0 驱动（`tools/douyin`，固定版本，`npm ci --prefix tools/douyin` 还原），每帖新建临时配置、用浏览器自己的 User-Agent、不导入 cookie、不登录。取标题、作者、正文、帖子图片地址。实测 9 次：图文、短链各次通过；`/video/` 直链会偶发被跳到精选页，第二次改走 `jingxuan?modal_id=` 后 3/3 通过；5–27 秒/条，5.1 和 7 都能跑。视频画面里的字和音频不在范围（画面用内置浏览器截帧；音频见上一行 read-video 的 11-29 复测）。图片地址带签名会过期。只在 Claude 的 shell 冒烟通过：Codex 和 agy 沙箱里 MSIX pwsh 起不来，Codex 沙箱起不动正常 Chrome，agy 沙箱的 shell 看不到工作目录外的脚本。Codex 曾冒充 Googlebot 拿到抖音给搜索引擎的版本，本项目不采用这条路。[记录](experiments/douyin-hotlist/RESULT.md) | 提取连续失败（抖音改版），或沙箱放开后补测 Codex/agy。 |
| 读飞书文档 · [feishu-reader](.agents/skills/feishu-reader/SKILL.md) | 采用项目技能 + 脚本 `tools/feishu/`（2026-12-02，用户自带） | 用户在 Mac 桌面上用过后移入本项目，脚本按字节复制。飞书开放平台用户授权（只读权限：文档、知识库、画板、媒体下载），只用 Python 标准库。`feishu_export.py` 从一个链接起按 `--depth` 递归导出 docx 和指向 docx 的知识库节点为 Markdown（表格、高亮块、引用、待办都转写；电子表格、多维表格只记链接）；`obsidian_export.py` 按知识库原层级导出到 Obsidian 仓库，下载图片和画板，站内链接改成双链。桌面上那次运行：递归导出 25 篇；Obsidian 导出 29 页、48 张画板、134 条站内链接，无错误（`obsidian_report.json`）。用户不要保留旧导出，只要流程：桌面带来的 25 篇导出已删，技能让 agent 把导出写到临时目录（仓库公开，`tools/feishu/export/` 也在 .gitignore）。同日 Claude 冒烟：用已存令牌 `--depth 0` 导出 1 页，1.3 秒。Codex、agy 未测。 | 令牌失效、飞书 API 改版，或要导出电子表格、多维表格时。 |
| B 站公开搜索 · [Agent-Reach](https://github.com/Panniantong/Agent-Reach/tree/8d9ecc1f5521fe7d223cde782aaa4005695e2671) 1.6.1 | 试验件，不整体采用 | Codex 原件实操：B 站搜索和详情免登录可用（yt-dlp 搜索被 412），字幕要登录，音频 567；YouTube 字幕与 read-video 同源。固定副本在 `experiments/agent-reach/`（不进 Git，按提交号恢复）。[实测记录](experiments/agent-reach/RESULT.md) | 需要按关键词找 B 站视频时再用；或上游放开免登录字幕。 |
| Agent 创作和渲染视频 · [Remotion](https://www.remotion.dev/docs/ai/skills) 4.0.547 | 首选（按需在项目里装） | 2026-11-27 同题实测通过：`create-video --blank --skills` 一条命令带 14 个官方技能；无头 Claude Code 读技能一次写对布局和 2 秒切点；改标题一行，二次渲染 3.5 秒；依赖 654 MB（含无头 Chrome）。技能只装在试验项目 `experiments/video-remotion/film/`，未装进本站加载目录。[实测记录](experiments/video-remotion/RESULT.md) | 要做视频时。已复测：无头 Claude 用 `PowerShell(npx remotion:*)` 规则全程自己改字、渲染、验收（32.6 秒）。 |
| HTML 创作与 MP4 导出 · [HyperFrames](https://github.com/heygen-com/hyperframes) 0.9.96 | 备选 | Codex 同题实测通过：一个 HTML 用 `data-start`/`data-duration` 表达切点，改标题时画面标题与网页 `<title>` 各改一行，渲染约 8.5 秒；浏览器 284 MB + FFmpeg + 102 MB npm。Codex 沙箱里 Chrome GPU 进程崩溃，靠单进程启动参数才出片；Claude 在普通 shell 复测不加参数、硬件 GPU 出片（CLI 5.9 秒）。[实测记录](experiments/video-hyperframes/RESULT.md) | 需要纯 HTML 工作流时再比。 |

本站管理的第三方技能当前为零。之后每个采用项记录上游提交、技能子目录、实际安装路径、冒烟样例和可恢复版本。已退役条目保留在表内，防止下轮重复安装。

11 月 25 日采用了带错误样例的日报日期检查，已集成在项目发布脚本中。对当前模板的三种错期情形均能保留上一期桌面日报，更换模板时重新验证。[本地对照](runs/2026-11-25.md)

## 平台可用性

2026-12-01 起项目同时面向 Windows 和 macOS，两台机器经 [GitHub 公开仓库](https://github.com/zihaohe1206-cloud/AAA) 同步，平台差异集中在 [`tools/platform.ps1`](tools/platform.ps1)。哪台做出新能力，就在这里登记；另一台值得有的，在 [NEXT.md](NEXT.md) 加一条「移植到 mac / win」。收件箱条目可加 `[win]`、`[mac]` 标签，只让能做的那台去领。[依据](experiments/cross-platform/RESULT.md)

| 能力 | Windows | macOS | 说明 |
| --- | --- | --- | --- |
| 采样、合并、账本、日报发布（discover、merge-leads、knowledge、publish-report） | 采用 | 测试通过，未实采 | 纯 PowerShell 7 逻辑和网络请求。2026-12-01 Mac（pwsh 7.7.0）：`test-discover`、`test-feedback`、`test-watch-releases`、`test-report-dates` 通过，`knowledge.ps1` 实跑读出账本 236 条；还没对网络实跑采样，也没跑 `publish-report`。`test-knowledge` 2026-12-02 移植：跨进程检查在 Mac 上改用另起的 pwsh，30 项全过。 |
| 技能链接 `start.ps1`、`inventory.ps1` | 采用 | 可用 | Windows 用目录 junction，Mac 用符号链接。2026-12-01 Mac 实跑：`start.ps1` 建了 3 个符号链接，`inventory.ps1` 能列出。2026-12-02 移植 `test-start` 时发现 Mac 上技能改名后旧符号链接删不掉（失效的符号链接不算目录，`-Directory` 列不出），已修 `start.ps1` 的非 Windows 分支；7 项全过。 |
| 找 agent 程序、额度、派活（dispatch、quota、codex-quota） | 采用 | 可用 | Mac 上 claude 查 `~/.local/bin/claude`，codex 查 PATH 和 `/Applications/Codex.app`，agy 查 PATH。2026-12-01 这台 Mac 三家 CLI 都没装。2026-12-02 用官方脚本装了 Codex 0.172.0（`~/.local/bin/codex`，已补进 Mac 候选路径，launchd 的 PATH 里没有它），`quota.ps1` 读到 5h 100%、周 36%，usable True。同日用官方脚本装 agy 1.5.21（`~/.local/bin/agy`），Google 登录后 5h、周都是 100%，usable True；`quota.ps1`、`dispatch.ps1` 原来直接调用 `agy`，改为经 `Get-AaaAgentExe` 找（Windows 结果不变）。同日用官方脚本装 Claude Code 2.1.333（`~/.local/bin/claude`，原候选路径直接命中），登录后 5h 80%、周 67%，usable True。三家额度在 Mac 上都可读。同日 `dispatch.ps1 -Agent agy -Kind code -Check` 实跑一次小任务（求和写文件，pwsh 验收）：low 档首轮通过，23 秒，耗 5h 额度约 0.22 个百分点、周额度约 0.05 个百分点。同一任务派给 codex、claude 也都是 low 档首轮通过，各 12 秒。Claude 桌面版自带的 CLI 在 `~/Library/Application Support/Claude/claude-code/<版本>/`，属私有运行时，不接。`test-dispatch` 2026-12-02 移植：Mac 上用 sh 写的假 agy，开跑前核对解析到的是假 agy，12 项全过，真额度不变。 |
| 通知 `notify.ps1` | 采用 | 可用 | Mac 用 `osascript` 通知中心，不能点开链接，链接写进正文。2026-12-01 Mac 实测：通知弹出，用户确认看到，不用另开权限。`test-notify` 2026-12-02 移植：Mac 上检查 osascript 文本（转义、换行、链接、跨进程中文），6 项全过。 |
| 心跳定时 `schedule.ps1` | 采用 | 可用 | Mac 用 launchd（`~/Library/LaunchAgents/com.aaa.heartbeat.plist`），安装前先 `-Install -DryRun`。2026-12-01 首次 Mac DryRun 发现 plist 写死带版本号的 `Cellar/powershell/7.7.0` 路径，已改用 `/opt/homebrew/bin/pwsh`；修复后 `test-heartbeat` 40/40 通过。2026-12-01 23:55 经用户同意 `-Install`：launchd 加载成功，RunAtLoad 首跑退出码 0，`.agent/heartbeat.jsonl` 记 `idle`。卸载：`./tools/schedule.ps1 -Uninstall`。 |
| 本地生图 local-image-gen、Krea 2 | 采用 | 不适用 | 依赖 RTX + CUDA + 便携 ComfyUI。Mac 要换 MPS 或 MLX 后端，需单独试验。 |
| 视频转写 read-video | 采用 | 未测 | 字幕路径应可用；whisper 走 CUDA，Mac 上需改设备；可执行文件按 winget 路径查找，要补 brew 路径。 |
| 读抖音 read-douyin | 采用 | 不适用 | `tools/douyin` 装的是 win32 原生包，Chrome 路径也只写了 Windows；Mac 上要重新 `npm ci` 并补路径。 |
| 读飞书 feishu-reader | 未测 | 可用 | 纯 Python 标准库，应能在 Windows 跑，但凭据目录和 `localhost:8765` 回调未在 Windows 试过。2026-12-02 用户在 Mac 上实际导出过。 |

## 技术发现方式

11 月 26 日查到 [VibeVideoAgent](https://github.com/Kling-Keye/VibeVideoAgent)。作者实现要求 Windows 用户使用 WSL2，本轮只借用“从成片的相关时点取证”的做法。用两份小动画对照后，将切点前后抽帧加入现有视频实验。尚未采用该工具。[实验记录](runs/2026-11-26.md)

| 方法 | 决定和依据 | 复查条件 |
| --- | --- | --- |
| [公开动态采样](tools/discover.ps1) + [分片合并排序](tools/merge-leads.ps1) | 采用。11 月 27 日加 `-HNStories`、`-Reddit`（Arctic Shift 公共归档）、`-YouTube`、`-OutDir`，合并按“主题相关 + 作者原作 + 亲历标题”排序。同窗 12 条预算盲评：两位评委都给 18 分，last30days 10 分；只看原作的排序比按时间/热度高 4–7 分，加主题项再高 4–5 分。[对比记录](experiments/rank-signal/RESULT.md) | 换窗口复测；离题 Show HN 偏多时加主题约束。 |
| [last30days 4.6.0](https://github.com/mvanhorn/last30days-skill/tree/ed7ec6752b766ea3eb62239b374900764e9b5453) | 不整体接入，只借发现模式的 Reddit 公共归档思路。Codex 原件实操：免费免密钥，单次 5–17 秒；普通主题检索同窗盲评不如本站（10 对 18，发现模式未参赛）；其 Reddit 归档思路已接入本站 `-Reddit`。[实测记录](experiments/last30days/RESULT.md) | 上游发布明显改进，或要比较发现模式时。 |
| [RSSHub](https://github.com/DIYgod/RSSHub) | 备选。能把网站变为订阅源，适合持续跟踪已经证明有价值的作者或栏目。 | 当网页跟踪出现具体缺口时，对该路由核对更新时间、覆盖与维护成本，再决定部署。 |
