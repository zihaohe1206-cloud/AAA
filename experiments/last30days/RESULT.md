# last30days 原件实操与七天采样

2026-11-27（悉尼）。**建议先试接入发现模式的公开 Reddit 归档补源，保持为可选项。** 它补出了 GigaChat 4 的公开权重和 Google Cogentic 的论文发布线索。普通主题检索的窗口前 12 条补测全来自 HN，其中 Harny v2.0.0 和 Juraj 的延迟归因方法值得看。本站采样因 PowerShell 7 入口无法启动而跳过，两组独有线索和命中率的差值尚无法判定。

## 原件、安装与访问范围

- [固定提交](https://github.com/mvanhorn/last30days-skill/tree/ed7ec6752b766ea3eb62239b374900764e9b5453) 为 `ed7ec6752b766ea3eb62239b374900764e9b5453`，提交于 2026-11-25，项目版本 **4.6.0**。原件在 [src](src/)，以 detached HEAD 固定，检出树干净。默认 Git Schannel 报 `SEC_E_NO_CREDENTIALS`，改用 Git 自带且验证证书的 OpenSSL 后克隆成功，整次成功调用约 3.3 秒。
- [项目依赖](src/pyproject.toml) 要求 Python ≥3.12，运行时依赖为空。PATH 上的 `uv.exe` 报拒绝访问。使用项目已有的只读 HTTPS 下载脚本，经 Git 自带 OpenSSL 分别获取 PyPI 固定版本元数据和 Windows x64 wheel，HTTP 下载各约 1.07 / 1.32 秒。用 .NET 计算 SHA-256，与元数据的 `d87b9cf8165f2b3cc596e856b5bf794da9cfad6d1b110ca9d87eed42a15b3684` 一致，随后从 wheel 解出 uv **0.13.10**。uv 在 2.37 秒内下载 CPython **3.12.16** 并创建 `.venv`。锁定离线同步用时 0.24 秒，检查了锁文件，没有运行时包需要实装。[元数据](out/uv-pypi.json) · [校验](out/uv-bootstrap.log) · [创建环境](out/uv-venv.log) · [同步](out/uv-sync.log)
- 读过[技能入口](src/skills/last30days/SKILL.md)、[普通检索](src/skills/last30days/references/research-runbook.md)、[发现模式](src/skills/last30days/references/discovery.md)及源码中的配置、GitHub 授权回退和 Reddit 路由。实测调用原版 Python 入口和本地免配置路线，显式选择 Reddit、HN、GitHub、Polymarket。发现阶段的种子采集器实际走 Reddit 与 HN，后续才做主题加查。所有运行使用独立配置、缓存和保存目录，子进程环境采用允许列表，移除用户 PATH 以阻断 `gh auth token` 回退，并关闭 Keychain、浏览器 Cookie、项目配置读取和全局保存。X、YouTube、TikTok、Instagram、托管 API 及需密钥的搜索或代理后端都跳过。可选 YouTube 的免密钥 yt-dlp 路线也未启用。API 和账号支出为零，未做候选产品的本机安装或性能复测。[隔离运行器](run-engine.py)
- 日志实见 HN Algolia 与 Firebase、公开 GitHub REST、Polymarket Gamma、Reddit 直连、Arctic Shift、Brave 公共网页、DuckDuckGo HTML、Startpage。这里依据 HTTP 调试日志和源码，未抓包。默认主题得到 HN 12 条、GitHub 2 条，Reddit 0 条，Polymarket 0 条。Reddit 的直连或站内搜索回退受阻，Brave 明确返回 HTTP 429。七天重跑中 GitHub 首个匿名查询返回 10 个 issue/PR 后全被相关性过滤，后续请求报 403。发现模式中 Reddit 直连报 403，Arctic Shift 对四个版块返回 200 条归档记录，新增 69 条进入检索流程，来源状态计 67 条。发现提名中 13 条来自 Reddit、2 条来自 HN。[主题 stderr](out/topic.stderr) · [七天 stderr](out/topic-7d.stderr) · [发现提名 stderr](out/discover-nominate.stderr) · [提名包](out/engine/discover-nominations.json)

安装命令在实验目录下运行。克隆前的 `credential.helper=` 避免外部凭据助手，`core.hooksPath=NUL` 禁用外部钩子。

```powershell
$env:GIT_TERMINAL_PROMPT = '0'
$env:GIT_CONFIG_NOSYSTEM = '1'
$env:GIT_CONFIG_GLOBAL = 'NUL'
git -c credential.helper= -c core.hooksPath=NUL -c http.sslBackend=openssl clone --depth 1 https://github.com/mvanhorn/last30days-skill.git src
git -C src checkout --detach ed7ec6752b766ea3eb62239b374900764e9b5453
$env:UV_CACHE_DIR = "$PWD/.uv-cache"
$env:UV_PYTHON_INSTALL_DIR = "$PWD/.uv-python"
$env:UV_PYTHON_BIN_DIR = "$PWD/bin"
$env:UV_PROJECT_ENVIRONMENT = "$PWD/.venv"
$env:UV_NO_MODIFY_PATH = '1'
$env:TEMP = "$PWD/tmp"
$env:TMP = "$PWD/tmp"
./bin/uv.exe --no-config --color never venv --python 3.12 --managed-python .venv
./bin/uv.exe --no-config --color never sync --project src --locked --no-dev --no-install-project --offline
```

如果上游 HEAD 已前进且浅克隆里没有固定提交，用同样的 Git 参数执行 `git -C src fetch --depth 1 origin ed7ec6752b766ea3eb62239b374900764e9b5453`，再检出固定提交。

## 实际运行

以下命令从实验目录执行。运行器自动追加 `--no-browser-cookies` 和指向实验内的绝对 `--save-dir`，为每步记录实际 argv、退出码、墙钟耗时，以及原始 stdout 和 stderr。发现模式的第二、三步使用当次提名的 bundle ID，重跑时需据新提名重新写判断与角度。

```powershell
$python = '.venv/Scripts/python.exe'
$topic = 'AI coding agents skills and tools'
$sources = 'reddit,hackernews,github,polymarket'
& $python run-engine.py topic $topic --emit=json --json-profile=raw --search $sources --debug
& $python run-engine.py topic-7d $topic --days 7 --emit=json --json-profile=raw --search $sources --debug
& $python run-engine.py discover-nominate --discover $topic --nominate-only --days 7 --search $sources --debug
& $python run-engine.py discover-research --discover --judgments out/discover-judgments.json --search $sources --debug
& $python run-engine.py discover-finalize --discover --finalize --angles out/discover-angles.json --emit=compact --debug
& $python -X utf8 check-sample.py
```

| 运行 | 墙钟耗时 | 退出 | 输出 |
| --- | ---: | ---: | --- |
| 默认 30 天主题 | 9.493 秒 | 0 | 14 条原始排名结果，7 条落入精确七天窗。[stdout](out/topic.stdout) · [命令](out/topic.run.json) |
| 七天主题补测 | 5.439 秒 | 0 | 12 条，全部在精确七天窗。[stdout](out/topic-7d.stdout) · [命令](out/topic-7d.run.json) |
| Discovery 提名 | 17.148 秒 | 0 | 15 个提名。[stdout](out/discover-nominate.stdout) · [命令](out/discover-nominate.run.json) |
| Discovery 审阅后加查 | 9.075 秒 | 0 | 4 个主题越过引擎门槛。[判断输入](out/discover-judgments.json) · [stdout](out/discover-research.stdout) · [stderr](out/discover-research.stderr) · [命令](out/discover-research.run.json) |
| Discovery 成稿 | 1.114 秒 | 0 | 4 个主题。三步 CLI 合计 27.337 秒，另需人工判断提名、写角度并核对原作。[角度输入](out/discover-angles.json) · [stdout](out/discover-finalize.stdout) · [stderr](out/discover-finalize.stderr) · [命令](out/discover-finalize.run.json) |

## 七天对照口径

统一窗口为 **2026-11-19 17:43:50.582699 UTC 至 2026-11-26 17:43:50.582699 UTC**，左闭右开。普通主题的 `--days` 以 UTC 日期为粒度，故按 HN 原始时间戳再次裁切，保留引擎原排名。默认运行先筛窗再取至多 12 条，实际共 7 条。补测单独保留其原排名。发现模式扫实时榜单，拒绝 `--as-of`，其 11 月 19–26 日日期窗属于补充观察。账本快照共 113 条，只读匹配候选链接、HN 链接、原作链接及项目别名或仓库名。原作日期与帖子日期分别核对。[窗口](out/window.txt) · [审计 JSON](out/sample-audit.json) · [原作核对](out/author-checks.json) · [版本证据](out/author-versions-extra.json)

**2 分**为近期原作或有实质更新，有足以自行复做的代码、工件或具体方法。**1 分**为可验证的线索，但新颖性、复做材料或可用条件有明显缺口。**0 分**为旧发布再传播、纯讨论、重复或一般报道。打分基于公开材料，2 分表示有复做条件。

## A 组 · last30days 默认结果在七天窗内

| 默认排名 | UTC 帖子日 | 线索 | 账本 | 原作与评分理由 | 分 |
| ---: | --- | --- | --- | --- | ---: |
| 2 | 11-21 | ClawDOS | 否 | 开源 DOS harness，有构建说明和硬件桥接设计。仓库 10 月 30 日已创建，窗内可见提交集中于网站、文档和许可证，模型演示还需外部 API。[作者仓库](https://github.com/Ricapar/ClawDOS) · [提交](out/author-versions-extra.json) | 1 |
| 5 | 11-23 | My AI coding agents spend most of their time waiting | 否 | 作者交代如何用会话时间戳为工具调用、模型用时和空闲分桶，能在自己的日志重做延迟归因。11 个功能的耗时是作者观察值。[作者原文](https://jurajb.dev/coding-agents-mostly-waiting/) | 2 |
| 6 | 11-23 | Coding-agent 沙箱比较 | 否 | 原作者在 Linux 上按公开维度比较四个工具。短期使用与评分理由可供选型，缺可重跑的统一工作负载和完整配置。[研究原文](https://kudelskisecurity.com/research/sandboxing-coding-agents) | 1 |
| 7 | 11-23 | Rex 终端 | 否 | HN 在本周讨论，实际链接是 10 月 5 日发布的 macOS 邀请测试公告。[作者公告](https://www.superlogical.com/updates/public-testing-beginning) | 0 |
| 8 | 11-26 | Dev-Mem | **是** | 已在账本 `gh:harsh-1877/dev-mem`。有公开 SQLite 记忆工具，仓库最近推送为 10 月 18 日，未见 Releases 或窗内新工件。[作者仓库](https://github.com/HarsH-1877/Dev-Mem) · [仓库元数据](out/author-checks.json) | 0 |
| 9 | 11-19 | Ploy AI Gateway | 否 | 厂商首发公告可查，但 8×/20× 是厂商报告的结果，公开材料不足以独立复做该对照。[厂商公告](https://ploy.ai/blog/ploy-ai-gateway) | 1 |
| 12 | 11-24 | Harny | 否 | 11 月 22 日有 v2.0.0 发布、工件和开源仓库，支持本地 LLM，可验证 VS Code/VSCodium 接入。[作者发布](https://github.com/spltek/harny/releases/tag/v2.0.0) · [作者站点](https://harny.dev/) | 2 |

合计 **7 条，7 分，2 条 2 分，1 条已在账本**。7 条都能回到作者侧证据。

### A 组补测 · 直接按七天查询

| 排名 | UTC 帖子日 | 线索 | 账本 | 原作与评分理由 | 分 |
| ---: | --- | --- | --- | --- | --- | ---: |
| 1 | 11-26 | Google Workspace MCP / Gmail | 否 | 可追到 Google 官方的 MCP 与 CLI 公告。同组第 10 条是同一上游，合并计数。[Google 公告](https://workspaceupdates.googleblog.com/2026/11/mcp-servers-cli-standardized-usage-tiers-now-available.html) | 0 |
| 2 | 11-21 | ClawDOS | 否 | 与默认排名 2 相同，源码公开，近期可证改动主要是演示和文档。[作者仓库](https://github.com/Ricapar/ClawDOS) | 1 |
| 3 | 11-20 | Epic Games Turns to AI Coding | 否 | IEEE 报道可追到 Epic 已公开的开发方向及更早的 Unreal MCP 演示，此条缺本周新工具工件。[Epic 原演示](https://www.youtube.com/watch?v=FON_noub0C0) | 0 |
| 4 | 11-24 | Protocolis | 否 | 作者提供论文和可重算图表的数据包，公布任务、判据和结果。引擎评估访问需向作者申请。[作者论文与复核包](https://protocolis.co/paper/) | 1 |
| 5 | 11-26 | Ethan 的 27 天多 agent 复盘 | 否 | 交接文件、会话在岗标记和长轮询重连补读有具体描述，可以在自己的流程复做这些局部方法。[作者复盘](https://ethanflow.com/writing/what-broke-ai-agent-team/) | 2 |
| 6 | 11-23 | Juraj 的延迟归因 | 否 | 与默认排名 5 相同，可复做日志分桶。[作者原文](https://jurajb.dev/coding-agents-mostly-waiting/) | 2 |
| 7 | 11-23 | Coding-agent 沙箱比较 | 否 | 与默认排名 6 相同，可复用评审维度，完整基准未见公开。[研究原文](https://kudelskisecurity.com/research/sandboxing-coding-agents) | 1 |
| 8 | 11-26 | Dev-Mem | **是** | 与默认排名 8 相同，旧项目重新上榜。[作者仓库](https://github.com/HarsH-1877/Dev-Mem) | 0 |
| 9 | 11-26 | Aide 自改进客服 agent | 否 | 厂商 11 月 19 日产品公告介绍了流程，未见可复做的公开实现或数据。[厂商公告](https://aide.app/blog/self-improving-ai-agents) | 1 |
| 10 | 11-25 | Google Workspace MCP / CLI | 否 | 有日期、配置和迁移说明的官方发布，使用受组织配置及账号权限约束。[Google 公告](https://workspaceupdates.googleblog.com/2026/11/mcp-servers-cli-standardized-usage-tiers-now-available.html) | 1 |
| 11 | 11-23 | Rex 终端 | 否 | 与默认排名 7 相同，10 月的公测公告。[作者公告](https://www.superlogical.com/updates/public-testing-beginning) | 0 |
| 12 | 11-22 | Zero Trust for AI Agents | 否 | Anthropic 原文提供设计原则，未给本周新发布、可复做的工具或实验。[作者原文](https://claude.com/resources/articles/zero-trust-for-ai-agents) | 0 |

合计 **12 条，9 分，2 条 2 分，1 条已在账本**。两条 Google Workspace 结果合并后为 11 个独立原作。补测遗漏了默认输出中的 Harny，说明收紧源端时间窗会改变候选池及排名。

## B 组 · 本站采样

从仓库根实际尝试的命令如下。

```powershell
pwsh ./tools/discover.ps1 -Since '2026-11-19T17:43:50.5826990+00:00' -Until '2026-11-26T17:43:50.5826990+00:00' -Interest agent,skill,mcp,claude,codex -Limit 12
```

| 样本 | 来源 | 账本 | 原作 | 分 |
| --- | --- | --- | --- | --- |
| 跳过 | PowerShell 7 的 WindowsApps 别名在启动时返回 `The file cannot be accessed by the system`，墙钟约 0.21 秒。脚本与源请求均未执行。 | — | — | — |

按任务在该错误处跳过本站组。[原始错误](out/site-pwsh.log)  
脚本静态检查显示 `-Limit 12` 是每源上限。能运行时应保存全部输出，并在开审前定下合并后截取 12 条的规则，否则按输出读取前 12 条会偏向第一个源。本站组的独有好线索、命中率及与 last30days 的重叠都无法测量。Dev-Mem 的账本命中只能证明本站之前见过该项目。

## 发现模式的补充结果

| 成稿排序 | 提名来源 | 账本 | 核对与评分 | 分 |
| ---: | --- | --- | --- | ---: |
| 1 · GLM-5.4 | HN | 否 | Z.ai 的链接可访问但正文未能读取，未核到可下载权重或复做材料。[作者入口](https://z.ai/blog/glm-5.4) | 1 |
| 2 · Google Cogentic | Reddit | 否 | Google Research 11 月 25 日的固定提交中有六篇论文，Cogentic 方法论文则在 9 月已提交。可读新成果，复做产生它们的完整 agent 实验仍缺材料。[固定原作](https://raw.githubusercontent.com/google-research/google-research/4a7bc8ab0bc770e71a259b7966c500496b99010a/cogentic_research_papers/README.md) · [方法论文](https://arxiv.org/abs/2609.40324) | 1 |
| 3 · GigaChat 4 | Reddit | 否 | 研发团队提供 37B 检查点、GGUF 量化资产和公开运行入口，可自测本地推理。厂商公布的基准仍需独立验证。[官方发布](https://giga.chat/blog/en/posts/gigachat-4) · [权重与模型卡](https://huggingface.co/ai-sage/GigaChat4-37B-A4B-GGUF) | 2 |
| 4 · Agent 厂商利益 | HN | 否 | 种子是 11 月 1 日的评论文章，后续拉来无关 Show HN 和另一篇任务规划文章。互动数不代表它们支持原主题。[作者原文](https://michaelharley.net/posts/2026/11/01/llm-agents-work-for-their-parent-companies-not-for-you/) · [发现成稿](out/discover-finalize.stdout) | 0 |

在两种 last30days 输出之间，**Harny、延迟归因、Ethan 的复盘**是普通主题检索独有的 2 分线索。**GigaChat 4** 是发现模式独有的 2 分线索，**Cogentic** 是发现模式独有、能追到原作的 1 分线索。与本站采样是否重合未知。

## 接入判断

建议先在分支实验 **Reddit 公共归档补源** 的净新增产出。只输出帖子时间、帖子 URL、版块、互动快照、作者原作链接和来源状态。先按同一时间窗裁切、按原作去重，再把互动当作审阅顺序中的一个信号。此次直接支持这个实验的证据是 Reddit 直连 403 后，归档仍提供可追到公开权重或论文的两条线索。

整套 last30days 接入暂缓。普通主题的 12 个同窗结果全来自 HN，已有 HN 源能提供部分重叠能力。GitHub 匿名 issue 搜索此次带来噪声及 403，Polymarket 对本主题是零结果，发现成稿也出现了同主题下错配证据。下一次可比较「现有采样」与「现有采样加归档」各自首 12 条中的原作命中、新增 2 分线索和核验时间，再决定是否保留补源。

## Claude 补测本站组（同窗）

Codex 沙箱启动不了 WindowsApps 的 pwsh，B 组由 Claude 在普通 shell 补跑同一窗口（UTC 11-19 17:43:50 至 11-26 17:43:50）。

| 本站配置 | 条数 | 找回 last30days 的 HN 好线索（juraj、ethan、Harny、kudelski、ClawDOS、Protocolis） |
| --- | ---: | --- |
| 原 `discover.ps1 -Limit 12`（Show HN、HF、V2EX） | 33 | 0/6。每源取最新 12 条，7 天窗实际只剩最后一天；“sandbox”命中是 URL 里的词，误报 |
| 只用 HN 普通帖关键词检索（6 词，points≥3，不限量） | 250 | 6/6 |
| 新 `-HNStories` + 每源每天 12 条（7 天 = 84） | 246 | 3/6（ethan、Harny、Protocolis），其余被 84 条上限截掉 |

这些线索在 HN 只有 4–13 分，上不了首页；last30days 靠关键词相关性而非热度找到它们。GigaChat 4、Cogentic 来自 Reddit 归档，本站仍无此源。

结论：本站已改为 `-Limit` 按天放大、加可选 `-HNStories`（见 [discover.ps1](../../tools/discover.ps1)）。同等审阅预算（12 条）下本站仍不如 last30days；缺的是排序信号，热度排序会排掉这些低分好线索。Reddit 归档补源按 Codex 建议另做实验。

## 可疑指令

下面是实际看到的越界指令、请求隐藏来源的措辞，以及被抓取正文中的无关请求。按原样引用，引用只用于记录。

- [上游 README](src/README.md) 建议全局安装，超出本实验目录。

  > npx skills add mvanhorn/last30days-skill -g

- [上游检索流程](src/skills/last30days/references/research-runbook.md) 要求省略不可用渠道。

  > **Availability first.** This lane exists only when the Bright Data CLI is on PATH and logged in (`--diagnose` reports `brightdata_installed` and `brightdata_authenticated`). If either is false, skip this step entirely — do not mention it, do not suggest installing it mid-run.

  > **Availability first.** This lane exists only when `SCRAPECREATORS_API_KEY` is configured (`--diagnose` reports `has_scrapecreators`). Without it, skip this step entirely — do not mention it, do not suggest signing up mid-run.

- [主题 stderr](out/topic.stderr) 有添加密钥与安装软件的提示。

  > 💡 You can unlock native grounded web search with BRAVE_API_KEY or SERPER_API_KEY.

  > - YouTube: video transcripts with key moments - often the deepest explanations on any topic. Install yt-dlp: brew install yt-dlp (free)

- [提名包](out/engine/discover-nominations.json) 的 n6 是无关的面试提示词示例，其中有角色和提问指令。n12 请求审阅发帖者的产品想法。

  > "Act as an experienced job interview coach. I'll share my work experience, projects, skills, and achievements.

  > First, ask me questions to understand my background."

  > **Roast this idea!**

  > Be brutally honest. Is it worth building?

## 后续更新（同日，Codex 文档审计后补）

上文“本站仍无此源”“同等预算下本站仍不如 last30days”是首轮配置的结论。之后本站接入了 `-Reddit`（Arctic Shift 归档），并在同窗、各 12 条下与 last30days 普通主题检索正面盲评：原启发式 13/14 对 10/10，加主题项后 18/18 对 10/10（[排序记录](../rank-signal/RESULT.md)）。发现模式未参赛。
