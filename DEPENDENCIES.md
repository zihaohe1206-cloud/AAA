# 公共依赖登记

安装规则见 [AGENTS.md](AGENTS.md)。这里只登记本项目安装或明确依赖的公共程序。

| 依赖 | 版本与位置 | 用途 | 安装 | 验证 | 卸载 |
| --- | --- | --- | --- | --- | --- |
| PowerShell 7 | 7.7.0，当前用户 MSIX，`%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe`，2026-11-25 | 运行采样、盘点、发布脚本 | `winget install --id Microsoft.PowerShell -e --source winget` | `powershell -NoProfile -ExecutionPolicy Bypass -File tools/start.ps1` | `winget uninstall --id Microsoft.PowerShell -e` |
| yt-dlp | 2026.11.23，用户范围，`%LOCALAPPDATA%\Microsoft\WinGet\Packages\yt-dlp.yt-dlp_*`，2026-11-27 | `tools/read-video.ps1` 取视频信息、字幕、音频 | `winget install --id yt-dlp.yt-dlp -e --source winget --scope user` | `yt-dlp --version` | `winget uninstall --id yt-dlp.yt-dlp -e` |
| FFmpeg | 9.1 full（Gyan），用户范围，`%LOCALAPPDATA%\Microsoft\WinGet\Packages\Gyan.FFmpeg_*`，2026-11-27 | 音频转 16 kHz、抽帧 | `winget install --id Gyan.FFmpeg -e --source winget --scope user` | `ffmpeg -version`；`ffprobe -version`（read-video 启动时也检查它） | `winget uninstall --id Gyan.FFmpeg -e` |
| uv | 0.13.10，用户范围，`%LOCALAPPDATA%\Microsoft\WinGet\Packages\astral-sh.uv_*`，2026-11-27 | 还原 `tools/video` 的 Python 3.12 环境 | `winget install --id astral-sh.uv -e --source winget --scope user` | `uv --version` | `winget uninstall --id astral-sh.uv -e` |
| Node.js | v26.13.1 LTS（npm 11.20.0），经 fnm 1.39.0 装在 `%APPDATA%\fnm\node-versions`，用户 PATH 加了 `%APPDATA%\fnm\aliases\default`，2026-11-27 | Remotion、HyperFrames 等 npm 工具 | `winget install --id Schniz.fnm -e --source winget`；`fnm install --lts`；把上述 default 目录加入用户 PATH。`OpenJS.NodeJS.LTS` 只有机器范围安装包，winget 报“找不到适用的安装程序” | `node --version` | 从用户 PATH 删该目录；`fnm uninstall 26.13.1`；`winget uninstall --id Schniz.fnm -e` |
| 转写环境 | `tools/video/pyproject.toml` + `uv.lock`：faster-whisper 1.2.1、av<16、CUDA 12.9 cublas/cudnn wheel；模型缓存 `tools/video/.hf`（large-v3-turbo 约 1.6 GB） | 无字幕视频的本地语音转文字 | `cd tools/video; uv sync`（read-video 首次转写时自动执行） | `./tools/read-video.ps1 -Url <链接> -ForceTranscribe` | 删 `tools/video/.venv`、`tools/video/.hf` |

2026-11-27：winget 装完后当前进程的 PATH 不会刷新，新开进程即可。Codex workspace-write 沙箱执行 WinGet 包目录里的 yt-dlp、uv 报 `Access is denied`，Codex 侧未测。根因：`codex sandbox -- <yt-dlp.exe> --version` 报 `CreateProcessAsUserW failed: 5`；`WinGet\Packages\<包>` 目录对 `CodexSandboxUsers` 有继承的 RX，但 winget 解压后移入的 exe 只带 PC/Administrators/SYSTEM 的 ACL，没有继承。fnm 装的 node、系统 git 在沙箱里能跑。可选修法（改文件权限，未执行，等用户决定）：`icacls "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\yt-dlp.yt-dlp_Microsoft.Winget.Source_8wekyb3d8bbwe" /reset /T`，uv、FFmpeg 目录同理；撤回是重装该包。

2026-11-26 本会话 PATH 中第一个 pwsh 来自 Codex 私有运行时；默认启动检查会接受该路径。先在当前 PowerShell 进程设置 `$env:AAA_PWSH = Join-Path $env:LOCALAPPDATA 'Microsoft/WindowsApps/pwsh.exe'`，再调用启动脚本，可显式验证公共版本。本轮用这个公共入口运行采样与验收，未改动依赖规则或系统 PATH。
