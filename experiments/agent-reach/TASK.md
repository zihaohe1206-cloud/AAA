# 任务：拿 Agent-Reach 原件实操读视频（Codex 负责）

背景：本项目（见仓库根 AGENTS.md、METHOD.md）现在读不到视频内容。用户要求“别人分享的东西拿原件实操”。Claude 同时在 experiments/video-transcribe/ 做 yt-dlp + whisper 路线，两边用同一输入对照。

只在 `experiments/agent-reach/` 内工作，不改仓库其他文件，不提交 Git。

1. 把 https://github.com/Panniantong/Agent-Reach 克隆到 `experiments/agent-reach/src/`，记下提交号。先读 README、安装说明、入口代码和依赖清单，写下它会访问哪些文件、外部服务，有没有读浏览器登录或改系统设置。
2. 只用不需要登录、不需要 API Key 的渠道。不要运行任何复制 Chrome 登录、扫码登录或读取浏览器 cookie 的命令；遇到需要登录的步骤就记下并跳过。
3. 依赖用 uv 建独立环境（uv 已装在本机 PATH：`uv`；yt-dlp、ffmpeg 也已在 PATH）。环境放在 `experiments/agent-reach/.venv`，不要全局 pip install。
4. 同一输入：
   - YouTube 视频 `https://www.youtube.com/watch?v=EwKCAgt4aKI`（Remotion 技能教程，588 秒）：取视频信息和字幕（英文），存为 `out/youtube-EwKCAgt4aKI.*`。
   - B 站：用它的 bilibili 渠道搜 “Claude Code 技能”，取前 5 条的视频信息；再对第一条试取字幕（作者说字幕要登录，确认是否如此，不要登录）。本机 yt-dlp 直接搜 B 站返回 HTTP 412。
   - 另试 `agent-reach channels` 和它的 web 阅读一个页面 https://www.remotion.dev/docs/ai/coding-agents 。
5. 每一步记命令、耗时、成功/失败、原始报错。字幕记行数、字符数和前 20 行。
6. 结果写到 `experiments/agent-reach/RESULT.md`：版本、安装命令、每步实际输出、局限、安全观察（它碰了哪些文件或网络），以及你对“是否值得采用到本项目”的判断和理由。
