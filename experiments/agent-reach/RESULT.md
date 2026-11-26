# Agent-Reach 免登录实测

2026-11-27（悉尼）。**暂不整体采用。** YouTube 英文字幕和 B 站公开检索都跑通。YouTube 走的仍是上游锁定的 yt-dlp，适合优先读已有字幕。B 站搜索是这次实测中独立于 yt-dlp 的新增能力。B 站字幕在播放器信息调用前就缺少登录凭据，这条路线没有解决免登录读 B 站视频内容的需求。

## 原件与安装

- 上游 `Panniantong/Agent-Reach`，提交 `8d9ecc1f5521fe7d223cde782aaa4005695e2671`（2026-11-24），版本 **1.6.1**，MIT。原件位于 [src](src/)，检出树干净。[固定提交](https://github.com/Panniantong/Agent-Reach/tree/8d9ecc1f5521fe7d223cde782aaa4005695e2671)
- 从 [README](src/README.md)、[安装说明](src/docs/install.md)、[依赖](src/pyproject.toml) 和 [约束](src/constraints.txt) 跟到 [CLI 入口](src/agent_reach/cli.py)、[运行时入口](src/agent_reach/runtime/cli.py) 以及 [YouTube](src/agent_reach/channels/youtube.py)、[B 站](src/agent_reach/channels/bilibili.py)、[Web](src/agent_reach/channels/web.py) 的实现。安装说明推荐的 `uv tool install` 和 `agent-reach setup` 会在用户环境安装程序、写 Agent 技能目录并配置默认渠道。本次用本地原件构建 wheel，手动在同一 venv 安装 B 站后端。想复测直接使用现有 venv。
- 核心依赖为 requests、loguru、PyYAML、`yt-dlp[default]==2026.8.19`。B 站使用工具登记中的已测试版本 `bilibili-cli==0.6.2`，实装 `bilibili-api-python==17.4.2`。uv 为 **0.13.10**，Python 为 **3.12.16**。完整 47 个实装包见安装日志。[工具登记](src/agent_reach/runtime/tools.py) · [安装日志](out/uv-install.log)

以下命令从 `experiments/agent-reach/` 执行。

```powershell
$env:GIT_TERMINAL_PROMPT = '0'
git -c credential.helper= -c http.sslBackend=openssl clone --depth 1 https://github.com/Panniantong/Agent-Reach src
git -C src rev-parse HEAD

$env:UV_CACHE_DIR = "$PWD\.uv-cache"
$env:UV_PYTHON_INSTALL_DIR = "$PWD\.uv-python"
$env:UV_PYTHON_BIN_DIR = "$PWD\bin"
$env:UV_NO_MODIFY_PATH = '1'
$env:TEMP = "$PWD\tmp"
$env:TMP = "$PWD\tmp"
.\bin\uv.exe --no-config --color never venv --python 3.12 --managed-python .venv
.\bin\uv.exe --no-config --color never pip install --python .venv/Scripts/python.exe --index-url https://pypi.org/simple -c src/constraints.txt ./src bilibili-cli==0.6.2

.\.venv\Scripts\python.exe run-experiment.py
.\.venv\Scripts\python.exe run-experiment.py bilibili-details
.\.venv\Scripts\python.exe run-experiment.py bilibili-raw-search
```

| 步骤 | 耗时 | 实际结果 |
| --- | ---: | --- |
| `git -c credential.helper= clone --depth 1 … src` | 0.167 s | 退出 128，`schannel: AcquireCredentialsHandle failed: SEC_E_NO_CREDENTIALS (0x8009030e)`。[原始日志](out/clone.log) |
| 上述使用 OpenSSL 的 `git clone` | 1.662 s | 退出 0。TLS 后端仅通过 Git 单次参数切换。[原始日志](out/clone-openssl.log) |
| `Get-Command uv,yt-dlp,ffmpeg`、`uv --version`、`yt-dlp --ignore-config --version` | 0.247 s | PATH 能定位 uv 和 yt-dlp，执行均报 `Access is denied`。ffmpeg 的 WinGet 包目录存在，PATH 未找到命令。复制 PATH 上的 uv 也被拒绝。字幕与信息两步最终均未用 ffmpeg。[预检](out/prerequisites.log) · [复制错误](out/uv-bootstrap.log) |
| 从官方 GitHub Release 取 uv | 0.121 / 0.095 / 0.138 / 0.027 s | Git 自带 curl 与系统 curl 均报 Schannel 错误，`Invoke-WebRequest` 报安全包无可用凭证，Node fetch 报 `connect EACCES`。[Git curl](out/uv-download.stderr.log) · [系统 curl](out/uv-download-tls12.stderr.log) · [PowerShell](out/uv-download-iwr.stderr.log) · [Node](out/uv-download-node.log) |
| `fetch-https.ps1` 分别获取 `https://pypi.org/pypi/uv/json` 和其中的 `uv-0.13.10-py3-none-win_amd64.whl` | 1.204 / 1.286 s | 两次 HTTP 200。使用 Git 附带的 OpenSSL 和 CA，保留主机名及证书验证。初次展开遇到 PowerShell 模块不兼容，后用 .NET ZipFile 提取 wheel 内的 `uv.exe` 并运行，3.576 s、退出 0。wheel SHA-256 与发布元数据一致（`d87b9cf8165f2b3cc596e856b5bf794da9cfad6d1b110ca9d87eed42a15b3684`）。[下载](out/uv-bootstrap-pypi.log) · [提取校验](out/uv-bootstrap-extract.log) · [取得 wheel 的脚本](fetch-https.ps1) |
| 上述 `uv venv` | 4.196 s | 退出 0，下载托管 CPython 并创建 `.venv`。[日志](out/uv-venv.log) |
| 上述 `uv pip install` | 8.857 s | 退出 0，本地构建 Agent-Reach 和安装依赖。[日志](out/uv-install.log) |

## 命令及结果

表中的 `agent-reach` 为 `.venv/Scripts/agent-reach.exe`。耗时是外层进程墙钟时间，包含 Python 启动。每步的 `out/*.run.json` 记录完整参数、退出码、耗时和输出文件名，`*.json` 保留 CLI 原始 stdout，`*.stderr.log` 保留原始 stderr。实验使用独立的空用户目录。

| 命令 | 耗时 | 退出 | 实际输出 |
| --- | ---: | ---: | --- |
| `agent-reach version` | 1.516 s | 0 | `1.6.1`，`install_method: other`。[输出](out/version.json) |
| `agent-reach channels` | 1.484 s | 0 | 14 个渠道，YouTube、B 站及 Web 各自列出动作和后端。B 站登录状态为 false。列表只表示程序识别的渠道。[输出](out/channels.json) |
| `agent-reach youtube read https://www.youtube.com/watch?v=EwKCAgt4aKI --timeout 28` | 8.734 s | 0 | `yt-dlp`；*Generate Animated Videos with Claude Code (Remotion Agent Skill Tutorial)*，Snapper AI，2026-01-22，588 秒，16,221 次观看、159 个赞，含简介。[输出](out/youtube-EwKCAgt4aKI.info.json) |
| `agent-reach youtube subtitle https://www.youtube.com/watch?v=EwKCAgt4aKI --lang en,en-orig --timeout 28` | 9.219 s | 0 | `yt-dlp`；`en`，**281 行、10,720 字符**（Unicode 字符，含换行）。Reach 从 WebVTT 去掉时间戳、标签及相邻重复，JSON 没有标记字幕来自人工还是自动生成。[原始 JSON](out/youtube-EwKCAgt4aKI.subtitle.json) · [全文](out/youtube-EwKCAgt4aKI.subtitle.txt) · [计数和前 20 行](out/youtube-EwKCAgt4aKI.subtitle.summary.json) |
| `agent-reach bilibili search "Claude Code 技能" --limit 5 --timeout 28` | 10.453 s | 0 | `bili-cli`；5 个搜索项，4 个有 BV 号。第 3 项是课堂课程，下面有原始证据。[输出](out/bilibili-search.json) |
| `python run-experiment.py bilibili-raw-search` | 2.609 s | 0 | 复查同一开源后端在标准化之前的字段。第 3 项返回 `type: ketang`、空 `bvid` 和课程地址。[输出](out/bilibili-search-native-fields.json) · [DNS](out/bilibili-search-native-fields.stderr.log) |
| `agent-reach bilibili search "Claude Code 技能" --limit 10 --timeout 28` | 3.437 s | 0 | 保留原排名，取第 6 项补齐第五个普通视频。[输出](out/bilibili-search-extended.json) |
| `agent-reach bilibili read BV1h3W76wEem --timeout 28` | 3.141 s | 0 | 第 1 项详情。[输出](out/bilibili-1.info.json) |
| `agent-reach bilibili read BV1VpyZzUEsw --timeout 28` | 3.157 s | 0 | 第 2 项详情。[输出](out/bilibili-2.info.json) |
| `agent-reach bilibili read BV1XiD5BQEAj --timeout 28` | 3.250 s | 0 | 第 4 项详情。[输出](out/bilibili-4.info.json) |
| `agent-reach bilibili read BV1dvK16BEki --timeout 28` | 3.188 s | 0 | 第 5 项详情。[输出](out/bilibili-5.info.json) |
| `agent-reach bilibili read BV1KjoxBoEQJ --timeout 28` | 2.859 s | 0 | 第 6 项详情。[输出](out/bilibili-fifth-video.info.json) |
| `python run-experiment.py bilibili-details` 内的安全预检 | 0.203 s | 0 | 确认隔离目录无有效 B 站登录，`browser_cookie3` 模块解析到 Reach 的禁用替身，然后在实验状态明确设置 `session_reuse.bilibili.blocked=true`。[实际命令](out/bilibili-isolation.run.json) · [输出](out/bilibili-isolation.stdout) |
| `agent-reach bilibili subtitle BV1h3W76wEem --timeout 28` | 3.657 s | 1 | `NEED_LOGIN: Bilibili is not logged in`。[原始 JSON](out/bilibili-1.subtitle.json) |
| `bili video BV1h3W76wEem --subtitle --json` | 2.968 s | 0 | 详情返回成功，`subtitle.available=false`，字幕文本为空，0 行、0 字符，无前 20 行。原始 stderr 为 `⚠️  获取字幕失败: 获取播放器信息: Credential 类未提供 sessdata 或者为空。`。[JSON](out/bilibili-1.native-subtitle.json) · [stderr](out/bilibili-1.native-subtitle.stderr.log) |
| `agent-reach web read https://www.remotion.dev/docs/ai/coding-agents --timeout 28` | 3.812 s | 0 | 首个后端 `jina` 成功。标题 *Make videos with coding agents \| Remotion*，2,324 字符、45 行，含安装 Remotion Skills、启动 Studio 和调用编码 agent 的说明。正文锚点指向 `/docs/agents`，响应 JSON 的 URL 字段保留输入地址。[输出](out/web-remotion.json) · [Remotion 原页](https://www.remotion.dev/docs/agents) |

### B 站结果

| 搜索排名 | 标题 | 作者 | 时长 | 搜索快照播放数 |
| ---: | --- | --- | ---: | ---: |
| 1 | Claude(Code)桌面APP，保姆级全攻略，一期视频精通，顶级Agent软件长什么样？（`BV1h3W76wEem`） | 技术爬爬虾 | 47:14 | 462,046 |
| 2 | 2026最新Claude Code保姆级教程，如何在国内稳定使用Claude Code，教你3步搞定，让你少走99%的弯路！（`BV1VpyZzUEsw`） | AI大模型波奇酱 | 16:45 | 14,529 |
| 3 | Claude Code 底层源码深度剖析（课堂课程 `ss983608518`） | IT周瑜 | — | 1,076 |
| 4 | Claude Code 接入微信、一行命令把Claude Code装进微信、保姆级教程、微信支持Claude Code（cc-connect）远程开发（`BV1XiD5BQEAj`） | 下班学AI | 7:38 | 41,637 |
| 5 | 有了这7个Skills技能包，Claude Code才真的是无敌的存在，新手必备，超简单好用，小白也能玩转AI赛道（附技能安装包）（`BV1dvK16BEki`） | AI入门佬 | 4:32 | 51,798 |
| 6 | 8分钟搞定！Claude Code 保姆级安装+原理+真实用法（国内直连）（`BV1KjoxBoEQJ`） | 人工大黑 | 8:14 | 2,164,493 |

前五条里的课程可在搜索原始数据中识别。普通视频详情入口验证 BV 号，所以课程地址未交给该入口。首条字幕的错误来自依赖的播放器信息方法。它在发出该请求之前检查 `sessdata`，因此本次验证了此实现的登录要求，该视频是否有字幕仍未知。在同一查询上，用户原先报告 yt-dlp 直搜得到 HTTP 412，本轮的 Agent-Reach 使用不同后端并成功返回。HTTP 412 是用户报告的对照条件，本轮未重跑。

## 文件、网络和登录边界

- [实验脚本](run-experiment.py) 为子进程使用独立 `USERPROFILE`、应用数据、缓存和临时目录，确保从空状态启动。代码会读取该目录下的 `.agent-reach/config.yaml`（代理配置）和 `update-check.json`（只读已有缓存）、状态表及受管理的原生会话目录。磁盘实见 `profile/.agent-reach/state.json`、状态写锁和空的 `sessions/bili-cli`，没有保存账号凭据。YouTube 字幕处理在该目录下短暂写 VTT，命令完成后清理。程序默认可能加载 yt-dlp 配置，本次让配置发现留在实验目录内并用 `YTDLP_NO_PLUGINS=1` 禁用插件。
- B 站原生依赖包含 `browser-cookie3`。Reach 调起 `bili` 时用 `PYTHONPATH` 把它替换成一个只会抛出 ImportError 的模块。B 站字幕另有一条独立的 OpenCLI Bridge 复用路径，源码可从相连浏览器导出站点 Cookie，也可能读取 Reach 自己保存的旧会话。实测前设定 `blocked=true`，其入口在寻找浏览器来源之前立即返回。原生字幕诊断也用了同一模块替身和空会话目录，`optional` 模式在没有保存凭据时直接返回。未执行扫码、浏览器 Cookie 读取、会话导入或设置命令。[会话环境](src/agent_reach/runtime/sessions.py) · [禁用替身](src/agent_reach/runtime/no_browser_cookies/browser_cookie3.py) · [会话复用代码](src/agent_reach/runtime/session_reuse.py)
- 安装访问了 GitHub、PyPI 及 `files.pythonhosted.org`。YouTube 请求由 venv 内的 yt-dlp 发给 YouTube 用于提取公开信息与字幕。B 站由 `bili-cli` 调公开 B 站接口，原生搜索诊断实见 `api.bilibili.com` 的 DNS 查询。Web 将指定 Remotion URL 交给 `r.jina.ai`；代码还有 `mcp.exa.ai` 回退，本次输出只记录 Jina 成功。这里的网络范围来自返回的后端、源码及 B 站 DNS 诊断，未做逐连接抓包。
- 未运行 `setup`、`update`、`browser setup`、`login`、`configure` 或转文字动作。依赖、缓存和状态均在实验目录。命令级环境变量随进程结束，无需恢复系统设置。原版的云端语音转文字需要 Groq 或 OpenAI Key，本轮没有测。

## 采用判断

保留固定版本作为试验件。若后续需要 B 站公开搜视频，可以继续试用这一渠道，先检查搜索项类型和 BV 号再取详情。若只要读 YouTube 已有字幕，现有 yt-dlp 路径可以直接产出，Agent-Reach 的额外收益是统一 JSON 和字幕清理。对于没有公开字幕的 YouTube 视频、需要登录的 B 站字幕以及时间轴和画面信息，本轮结果无法满足。Claude 的本地语音转写对照由其独立记录，本结论只基于这里的实际产出。
