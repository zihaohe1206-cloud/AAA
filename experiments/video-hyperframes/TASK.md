# 任务：用 HyperFrames 原件做同一条短片（Codex 负责）

背景见仓库 NEXT.md 第 3 项。Claude 同时在 `experiments/video-remotion/` 用 Remotion 做同一条片。只在 `experiments/video-hyperframes/` 内工作，不改仓库其他文件，不提交 Git。

公共工具（本机用户 PATH）：Node v26.13.1（`%APPDATA%\fnm\aliases\default\node.exe`）、npm/npx 11.20.0、ffmpeg 9.1、ffprobe。若沙箱拒绝执行它们，记原始报错，再在本目录内找可行办法（如上次你从 PyPI 取 uv wheel 的做法），不要读浏览器登录、不要全局安装。

1. 从 https://github.com/heygen-com/hyperframes 取原件：锁定一个发布版本或提交号，先读 README、CLI 入口、依赖和它会访问的网络/文件（是否下载浏览器、是否上传或调用云端 API、是否需要密钥）。需要 HeyGen 账号或付费 API 的路径不走。
2. 按作者说明的本地用法做短片，规格固定：
   - 1280x720，正好 5 秒，30fps，MP4（H.264）。
   - 0–2 秒：深蓝背景，居中大标题“每日技术观察”。
   - 2–5 秒：切换为金色背景，标题保留，下方字幕“今天试了两个视频工具”。
3. 验收（用 ffprobe/ffmpeg 自己核对，记录命令和输出）：能解码；时长 5.0±0.1 秒；分辨率 1280x720；在 1.9 秒和 2.1 秒各抽一帧，确认前蓝后金；在 3 秒抽帧，确认中文标题和字幕正常显示（不是方块）。抽帧图存 `out/`。
4. 把标题改成“每日技术观察 · 第二版”，重新渲染一次，记录改了哪个文件哪几行、渲染耗时。
5. 结果写到 `experiments/video-hyperframes/RESULT.md`：版本、安装命令、依赖（含它下载的浏览器等体积）、两次渲染耗时、验收输出、遇到的错误和恢复步骤、你对“作为 agent 视频工具是否好用”的判断。
