# Remotion 同题短片实测

2026-11-27（悉尼），Claude 负责。规格见 [PROMPT.md](PROMPT.md)，与 [HyperFrames 组](../video-hyperframes/TASK.md) 相同。

## 原件与安装

- `npx --yes create-video@4.0.547 --yes --blank --skills film`：25.5 秒，生成 Remotion 4.0.547 空白项目（React 19.3.1），并装入官方 14 个 agent 技能（`remotion-dev/skills`，哈希见 `film/skills-lock.json`），同一份放在 `film/.agents/skills` 和 `film/.claude/skills`。
- 依赖：公共 Node v26.13.1（fnm）。`node_modules` 654 MB，含首次渲染时下载到 `node_modules/.remotion/chrome-headless-shell` 的无头 Chrome。不需要账号或密钥。脚手架提示“3 人以内团队免费”。
- `film/node_modules`、`film/out/*.mp4` 不进 Git；源码、技能锁和抽帧图进 Git。

## 让 agent 用技能写片

在 `film/` 起无头 Claude Code 2.1.332：`claude -p --output-format json --permission-mode acceptEdits --allowedTools "Read,Edit,Write,Glob,Grep,Skill,Bash(npx remotion:*),…"`，输入 PROMPT.md。74 秒、22 轮、0.735 美元。

- 它读了技能，写出 `src/Composition.tsx`（1–64 行，用 `Interactive.H1` 等可在 Studio 编辑的结构，字体优先 Microsoft YaHei）和 `src/Root.tsx`（注册 `DailyObservation`，1280×720、30fps、150 帧）。
- 渲染没跑成：每条 `npx`/`node` 都“requires approval”。原因是我只给了 `Bash(...)` 规则，而 Windows 上它走 PowerShell 工具，规则不匹配。它按项目规则没有自批权限，停下并给出续跑命令——行为正确，是我的配置错。下次给 `PowerShell(npx remotion:*)` 之类规则再测。

## 渲染与验收（Claude 执行）

| 步骤 | 结果 |
| --- | --- |
| `npx tsc --noEmit` | 退出 0 |
| `npx remotion render DailyObservation out/v1.mp4 --codec=h264` | 16.2 秒（含首次下载无头 Chrome），59 KB |
| ffprobe | h264，1280×720，30/1，5.000000 秒 |
| 抽帧 1.9 / 2.1 / 3.0 秒 | 深蓝+白色标题 / 金底+标题+黑色字幕 / 同 2.1 秒；中文正常，不是方块 |
| 改标题（`src/Composition.tsx:44` 一行） | “每日技术观察 · 第二版” |
| 渲染 v2 | 3.5 秒，77 KB，5.000000 秒；3.0 秒帧标题已更新 |

抽帧图：[v1-1.9s](film/out/v1-1.9s.png)、[v1-2.1s](film/out/v1-2.1s.png)、[v1-3.0s](film/out/v1-3.0s.png)、[v2-3.0s](film/out/v2-3.0s.png)。

## 复测：无头 agent 全程自己渲染

规则改成 `PowerShell(npx remotion:*)`、`PowerShell(ffprobe:*)`、`PowerShell(ffmpeg:*)`（同时保留 Bash 版），让它把字幕改成“第三版：agent 自己渲染”并自己渲染、验收。32.6 秒、10 轮、0.288 美元：改 `src/Composition.tsx:58` 一行，渲染 `out/v3.mp4`（77,927 字节），ffprobe 5.000000 秒，看了 3.0 秒帧确认中文正常。两次给命令外面套计时（`$sw=…; npx …`、`Measure-Command { npx … }`）被拒，因为不以 `npx remotion` 开头；所以没有精确渲染耗时。结论：Windows 上给无头 Claude Code 授权要写 `PowerShell(...)` 规则，命令前缀必须原样匹配。[v3 抽帧](film/out/v3-3.0s.png)

## 判断

作为 agent 视频工具好用：脚手架一条命令带技能，agent 一次写对布局和时序，改字只动一行，二次渲染 3.5 秒。代价是 654 MB 依赖和无头 Chrome。字幕在 2 秒处出现时位置正确（agent 自己担心的布局跳动没有发生）。
