# HyperFrames 本地短片实验

两版都通过验收。HyperFrames v0.9.96 在这台 Windows 沙箱内用本地 HTML、Chrome Headless Shell 和 FFmpeg 生成了 1280×720、30 fps、5.000000 秒的 H.264 MP4。最终两次运行的命令墙钟耗时分别为 **8.55 秒**和 **8.46 秒**。

| 版本 | 成片 | HyperFrames 报告 | 命令墙钟 | 抽帧 |
| --- | --- | ---: | ---: | --- |
| 第一版 | [每日技术观察](out/observation-v1.mp4) | 7.0 秒 | 8.55 秒 | [1.9 秒](out/v1-1.9s.png) · [2.1 秒](out/v1-2.1s.png) · [3.0 秒](out/v1-3.0s.png) |
| 第二版 | [每日技术观察 · 第二版](out/observation-v2.mp4) | 6.9 秒 | 8.46 秒 | [1.9 秒](out/v2-1.9s.png) · [2.1 秒](out/v2-2.1s.png) · [3.0 秒](out/v2-3.0s.png) |

墙钟从调用 CLI 到进程退出，使用 PowerShell 的 `Stopwatch`。两次都复用了预装浏览器和已有的项目缓存，均为单 worker、软件截图捕获，两份日志的编译时间都四舍五入为 0.0 秒。0.09 秒的差值只反映这两次运行。[第一版原始日志](out/render-v1.log) · [第二版原始日志](out/render-v2.log)

## 原件、依赖和本地渲染路径

GitHub 标签 `v0.9.96` 指向 `230e5cd5a64ef9ec250105edf1c3df27ac98b0c8`。把该标签的源码检出到 `upstream/source/`，另从 npm 获取作者的 `hyperframes@0.9.96` 发布包，实际渲染用发布包的 `bin/hyperframes.mjs`。入口校验 Node 版本，然后加载 `dist/cli.js`。本地 `render` 把组合交给 Producer，由引擎在回环地址提供 HTML，Puppeteer 驱动 Chrome 截图，FFmpeg 编码，FFprobe 验证。作者文档的组合规则允许使用 HTML 的 `data-start`、`data-duration` 表达时序，本片没有动画脚本。[GitHub 发布](https://github.com/heygen-com/hyperframes/releases/tag/v0.9.96) · [锁定版 README](https://github.com/heygen-com/hyperframes/blob/v0.9.96/README.md) · [CLI 依赖](https://github.com/heygen-com/hyperframes/blob/v0.9.96/packages/cli/package.json) · [渲染入口](https://github.com/heygen-com/hyperframes/blob/v0.9.96/packages/cli/src/commands/render.ts) · [文件服务器](https://github.com/heygen-com/hyperframes/blob/v0.9.96/packages/engine/src/services/fileServer.ts)

| 依赖 | 实测版本和体积 |
| --- | --- |
| 本机 Node / npm（含 npx） | `26.13.1` / `11.20.0` |
| HyperFrames npm 包 | `0.9.96`，发布压缩包 8,674,918 字节。核对实际 SHA-512 与 npm integrity 一致 |
| 项目 npm 依赖 | `node_modules` 实际文件总计 102,452,233 字节。锁文件含 Puppeteer Core `25.19.0`、Puppeteer Browsers `3.3.0`、Hono Node Server `2.1.11`、esbuild `0.28.2` 和可选 sharp `0.35.5` |
| Chrome for Testing，Windows x64 Headless Shell | `158.0.8127.88`。CLI 首次下载，Google ZIP 的 `Content-Length` 为 127,879,225 字节（122.0 MiB），解压后的浏览器目录文件总计 297,885,803 字节（284.1 MiB） |
| FFmpeg / FFprobe | Gyan `9.1-essentials_build`。7z 下载 36,671,021 字节，`ffmpeg.exe` 110,590,976 字节，`ffprobe.exe` 110,374,912 字节 |
| 中文字体 | 使用系统字体 `Microsoft YaHei` / `Microsoft YaHei Bold`，CSS 也声明 Noto Sans CJK SC 本地备用。渲染时没有外链字体或素材 |

安装时访问 GitHub、npm registry、Google Chrome for Testing 下载站。浏览器由 HyperFrames 的 `browser ensure` 管理，检测和日志见 [浏览器安装记录](out/browser-install.log)。依据 CLI 源码和本次命令，渲染走回环服务器、独立临时浏览器配置、实验目录缓存及成片输出，本地路径无需 HeyGen 账号、密钥或付费 API。遥测、更新检查、自动更新和可选依赖自动安装已通过上游环境变量关闭。CLI 会查找启动目录的项目 `.env`，本实验目录没有该文件。没有使用浏览器现有登录配置，也没有调用上传或云渲染命令。网络范围来自源码和执行记录，未做抓包。[浏览器管理源码](https://github.com/heygen-com/hyperframes/blob/v0.9.96/packages/cli/src/browser/manager.ts) · [CLI 初始化](https://github.com/heygen-com/hyperframes/blob/v0.9.96/packages/cli/src/cli.ts)

## 安装与复跑

以下命令均从 `experiments/video-hyperframes/` 运行。源码、npm、浏览器、FFmpeg 和临时目录均留在实验目录内。

```powershell
New-Item -ItemType Directory -Force upstream,tools,out | Out-Null
git -c http.sslBackend=openssl clone --depth 1 --branch v0.9.96 https://github.com/heygen-com/hyperframes.git upstream/source
git -C upstream/source rev-parse HEAD
. .\environment.ps1
npm.cmd pack hyperframes@0.9.96 --ignore-scripts
npm.cmd install --save-exact --ignore-scripts --no-audit --no-fund hyperframes@0.9.96
# 用现有 package-lock.json 恢复时，用下面这条 npm 命令替代 install。
# npm.cmd ci --ignore-scripts --no-audit --no-fund

node --input-type=module -e "import {createWriteStream} from 'node:fs'; import {pipeline} from 'node:stream/promises'; const release=await (await fetch('https://api.github.com/repos/GyanD/codexffmpeg/releases/tags/9.1')).json(); const a=release.assets.find(x=>x.name==='ffmpeg-9.1-essentials_build.7z'); const r=await fetch(a.browser_download_url); if(!r.ok) throw Error('HTTP '+r.status); await pipeline(r.body,createWriteStream('tools/'+a.name));"
node -e "const d=require('node:crypto').createHash('sha256').update(require('node:fs').readFileSync('tools/ffmpeg-9.1-essentials_build.7z')).digest('hex'); console.log(d); if(d!=='835b9a733445ba7a56a37a26cf7bde84e2f3ce7da2a8ec984276bb2abb1b922c')process.exit(1);"
if ($LASTEXITCODE -ne 0) { throw 'FFmpeg archive hash mismatch' }
tar.exe -xf tools/ffmpeg-9.1-essentials_build.7z -C tools

node ./node_modules/hyperframes/bin/hyperframes.mjs browser ensure
node ./node_modules/hyperframes/bin/hyperframes.mjs lint composition
node --import ./chrome-local.mjs ./node_modules/hyperframes/bin/hyperframes.mjs render composition --output out/observation-v2.mp4 --format mp4 --fps 30 --workers 1 --no-browser-gpu --strict
.\verify.ps1 v2
```

锁定版 CLI 的 npm integrity 为 `sha512-2gD3hyd2r8flmjjWbSgxz+DC/tY444DZLfoDC0CK+Dxmwo0rGZLE7bj1F7rw1XIiP9MOkk1foFYuvh87+msuIQ==`。Gyan 7z 校验值取自发布 API 的 `digest`。[npm 发布元数据](https://registry.npmjs.org/hyperframes/0.9.96) · [Gyan FFmpeg 发布](https://github.com/GyanD/codexffmpeg/releases/tag/9.1) · [Chrome 下载包](https://storage.googleapis.com/chrome-for-testing-public/158.0.8127.88/win64/chrome-headless-shell-win64.zip)

第二版只改了 [`composition/index.html`](composition/index.html) 第 5 行的 HTML `<title>` 和第 59 行的画面 `<h1>`，两处加上 ` · 第二版`。标题居中，切到金色后以深蓝色底衬保留白色标题，字幕位于下方。复跑第一版时先暂存当前 `composition/index.html`，复制 [`revisions/v1.html`](revisions/v1.html) 到该路径，将输出名和验收参数改为 `v1`，最后恢复第二版源码。

## FFmpeg 验收

[验收脚本](verify.ps1) 执行下列命令，第二版换成对应 MP4 和 PNG 名称。每版完整解码和三次抽帧均返回 `exit=0`。[第一版验收](out/verify-v1.log) · [第二版验收](out/verify-v2.log)

```text
ffprobe -v error -count_frames -select_streams v:0 -show_entries stream=codec_name,width,height,pix_fmt,r_frame_rate,avg_frame_rate,nb_read_frames:format=duration,format_name -of json out/observation-v1.mp4
ffmpeg -hide_banner -v error -xerror -i out/observation-v1.mp4 -map 0:v:0 -f null -
ffmpeg -hide_banner -v error -xerror -y -ss 1.9 -i out/observation-v1.mp4 -map 0:v:0 -frames:v 1 -update 1 out/v1-1.9s.png
```

两版 `ffprobe` 均报告 `h264`、`1280×720`、`yuv420p`、`r_frame_rate=30/1`、`avg_frame_rate=30/1`、`nb_read_frames=150`、`duration=5.000000`，容器为 `mov,mp4,m4a,3gp,3g2,mj2`。两版 PNG 的 `(16,16)` 处在 1.9 秒为深蓝 `#0E2348`，2.1 秒及 3.0 秒为金色 `#DAA52D`。逐帧检查也显示第 59 帧（1.966667 秒）仍蓝，第 60 帧（2.000000 秒）已金。目视确认前段只有标题，后段保留当版标题并显示“今天试了两个视频工具”，两版 3 秒帧的中文均可读。[逐帧切换验收](out/verify-cut.log)

## 遇到的错误和恢复方式

- 沙箱 PATH 找不到 `ffmpeg` 和 `ffprobe`，PowerShell 报 `CommandNotFoundException`。枚举现有 WinGet 安装目录报“访问被拒绝”（`UnauthorizedAccessException`），直接调用推断的路径仍报 `CommandNotFoundException`。试取 npm 提供的旧版编解码器并确认二进制能执行，随后通过 Node 下载 Gyan 的 9.1 发行包，用 Node SHA-256 校验并解压到 `tools/`，卸下 npm 旧版。最终两版的编码和验收都用 9.1。
- PowerShell Web 请求报“基础连接已经关闭: 接收时发生错误”。系统与 Git 自带的 curl 都报 `schannel: AcquireCredentialsHandle failed: SEC_E_NO_CREDENTIALS (0x8009030e)`。Git 单次指定 `http.sslBackend=openssl` 后成功检出，npm registry 和后续 Node HTTPS 下载成功。`Get-FileHash` 在该 shell 报 `CommandNotFoundException`，改用 Node 的 `crypto`。
- 原始 CLI 命令到截图阶段后连续两个 30 秒心跳仍是 `framesCompleted=0`，随后中止。独立启动 Chrome Headless Shell 的 stderr 复现 `GPU process exited unexpectedly: exit_code=-1073741515` 和 `GPU process isn't usable. Goodbye.`，只加 `--disable-gpu` 仍有子进程崩溃。测试发现同一浏览器在单进程下能正常输出 DOM。最终用实验目录的 [`chrome-local.mjs`](chrome-local.mjs) 在启动时给 Puppeteer 加 `--disable-gpu`、`--in-process-gpu`、`--single-process` 并走 CDP 管道。发布包和上游源码未改动。这个启动方式把浏览器作业集中到单一进程，只用于本实验可信的本地 HTML。能正常启动多进程 Chrome 的环境可省略 `--import ./chrome-local.mjs`，本实验未在此类环境测试。[首次未完成渲染日志](out/render-v1-initial.log)
- 首轮出片时 lint 有两项错误和一项警告，涉及空时间线未明确声明，以及字体家族缺少 `@font-face`。两版同时补上 `data-no-timeline` 和本地字体声明后，用 `--strict` 重渲并重新验收。最终 0 错误，保留一项 `font_face_local_only` 警告。把项目移到缺少上述字体的机器时，需重新核对字形。

## Claude 补测：沙箱外（2026-11-27）

在 Claude 的普通 PowerShell 里沿用 `environment.ps1`，改用公共 FFmpeg 9.1 full，不加 `--import ./chrome-local.mjs`，不加 `--workers 1 --no-browser-gpu`：

```powershell
node ./node_modules/hyperframes/bin/hyperframes.mjs render composition --output out/outside-sandbox.mp4 --format mp4 --fps 30 --strict
```

退出 0，CLI 报 `rendered in 5.9s`、`hardware gpu`，墙钟 7.68 秒；ffprobe：h264、1280×720、5.000000 秒。说明 GPU 进程崩溃只出现在 Codex 沙箱，正常环境不需要单进程变通。

## 作为 agent 视频工具的判断

适合在渲染环境已验证的机器上做字幕、标题卡和简单分镜。这个样例用一个 HTML 就能表达布局和精确切点，第二版真正影响画面的改动只有一行，CLI 输出的阶段进度也能指出挂在何处。首次上手的主要成本是浏览器和 FFmpeg 的准备，以及这台 Windows 沙箱内耗时的 Chrome 启动排查。就本次证据，适合先在目标机器做一次短片冒烟，再让 agent 批量改文案和渲染。复杂动画、外部素材、并行 worker 和其他机器的可移植性尚未实测。

本实验会话没有暂存或提交。最终核对时发现并发提交 `ea21d09` 已带入部分早期实验文件。最终报告和验收更新留在工作区，现有提交历史保留。
