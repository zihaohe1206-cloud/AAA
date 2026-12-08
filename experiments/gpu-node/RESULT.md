# Windows 当 GPU 节点，Mac 当主机（2026-12-08/09）

用户决定：大部分工作在 Mac 上做，Windows 只负责用 GPU 跑模型，以减少两个平台各维护一套的负担（2026-12-08 原话「大部分工作都在 mac 上跑，小部分比如调用 windows 的 gpu 跑模型」）。

## 已经做好并验证的
- **网络**：两台都登录同一个 Tailscale 账号。Mac 上用 MagicDNS 设备名访问 Windows（名字只写在 `tools/gpu.local.json`）。实测 `tailscale ping` 直连，5–51ms。同时开代理软件（VPN 模式）时，默认路由走代理的 `utun9`，发往 100.x 的流量走 Tailscale 的 `utun8`，10 个包不丢、平均 6.9ms。只在同一个家庭局域网里测过，在外地跨公网的情况未测。
- **SSH**：用户在 Windows 上开了 OpenSSH，防火墙规则 `sshd-tailscale` 只放行 100.64.0.0/10。Mac 用专用密钥 `~/.ssh/aaa_win` 免密码登录（Windows 登录名不是用户文件夹名）。主机指纹单独记在 `~/.ssh/aaa_known_hosts`，没改 `~/.ssh/config`。
- **`tools/gpu.ps1`**（Mac 端）：`status`、`gen`、`start`、`stop` 四个动作。配置放在 `tools/gpu.local.json`（git 忽略，不把主机名和账号写进公开仓库）。`status` 实跑通过：RTX 5080 Laptop 16GB，读得到 Windows 控制台空闲分钟数。Windows 控制台 10 分钟内有输入时，`gen` 和 `start` 拒绝执行（对应 USER.md「用户要用电脑时停掉 GPU 任务」），加 `-Force` 可越过。
- **`tools/image/gen.py`**：新增 `--fetch`，经 `/view` 把输出图片取回本地 `tools/image/out/comfy/`；job 的 `image` 如果是本地文件，先经 `/upload/image` 上传。用模拟 ComfyUI 的假服务器测过：上传、改名、取回三项都通过。
- **`tools/image/serve.ps1`**：新增 `-Listen`，默认仍是 127.0.0.1，Windows 本机的用法不变。

## 端到端（2026-12-08 23:1x 本机时间）
- 用户在 Windows 上加了 8189 端口的防火墙规则（只放行 100.64.0.0/10），并在 `.claude/settings.local.json`（已加入 git 忽略）里只放行 `gpu.ps1 start` 和 `gpu.ps1 stop` 两条命令。之前由 agent 经 SSH 直接改防火墙、启动服务被自动模式拒绝，agent 没有绕过。
- `gpu.ps1 start -Force`：8 秒后 ComfyUI 有响应（用户当时在 Windows 前，所以加了 `-Force`）。修了一个 bug：在 Mac 上不能用 Join-Path 拼 Windows 路径。
- `gpu.ps1 gen`：1344x768 的 Z-Image nvfp4 一张，含冷启动加载模型共 24 秒，图片已取回 Mac，便签上的文字 "GPU @ HOME" 渲染正确。之后执行 `stop` 释放 GPU。
- 用户自己在 Windows 窗口里手动启动两次都没起来（窗口下没有 python 进程，原因不明），改由 `gpu.ps1 start` 远程启动后一次成功。

## Windows 端整理和 Strata 接入（2026-12-09）
用户同意的方案，由 `tools/gpu-node/setup-windows.ps1` 执行（用户在 Windows 的管理员 PowerShell 里运行；默认只预览，加 `-Apply` 才执行；可重复运行）：
- 停用计划任务「AAA heartbeat」（不删除），结束卡住的心跳进程。项目日常只在 Mac 上跑。
- 本地改动先存成补丁放到 `%LOCALAPPDATA%\AAA-gpu\`，再放弃，然后 `git pull --ff-only`；有未推送的提交就停下。整理前清点到的本地改动：263 个文件是本地误删（`experiments/video-remotion/film/.claude/skills/`），另有 code-art `.gitignore` 多一行 `gallery/`，这一行已在 Mac 上补进仓库。
- 稀疏检出只保留 `tools/image`、`tools/gpu-node`、`tools/video`、`experiments/krea2`、`experiments/anime`，以及根目录和这些目录各级父目录下的直属文件（cone 模式的规则）。被忽略的数据不动：生图模型 138.7GB、LoRA 训练环境、whisper。恢复全部文件：`git sparse-checkout disable`。
- 原计划删掉 `.uv-cache`，实测它和 `.venv` 是硬链接（`fsutil hardlink list` 显示同一个文件两个路径），删了腾不出空间，取消。两个训练环境统计出来 23.8GB，实际占用大约是一半。
- 防火墙规则 `strata-tailscale`：8080 端口只放行 100.64.0.0/10。
- Strata：固定用 v0.2.29 的官方 `install.ps1`（SHA256 `231b6323…`，agent 已读过：装到 `%LOCALAPPDATA%\Strata`，不要管理员权限，只改用户 PATH）。模型用 Qwen3.8-Flash-Next IQ3_XXS（官方数据：内存加显存 47GB、常驻内存 43GB，质量 great；用户在 IQ2_XS 39GB 和它之间选了它），`--access tailscale --port 8080`，开 API 密钥，存为 preset `aaa`。
- `gpu.ps1` 新增 `llm-status`、`llm-start`、`llm-stop`、`llm-chat`。密钥留在 Windows 上，需要时经 SSH 读取，不落盘也不打印。16GB 显存放不下两个服务，所以 `start` 会先停 Strata，`llm-start` 会先停 ComfyUI。

## Strata 实跑（2026-12-09）
- 下载量实际约 78GB（模型 75.8GB，含一个 47GB 分片和约 29GB 的查找表；看图组件 0.9GB；DFlash2 草稿模型 1.2GB），不是官方表里的 47GB（那是运行时的内存加显存占用）。第一次 `-Apply` 在第二个分片断了一次（huggingface.co WinError 10054，连接被对方重置），重跑后接着下完。
- 默认配置：128K 上下文，看图开（看图组件在 CPU 上跑），用 DFlash2 草稿，不调优。preset `aaa` 已保存。
- 实际监听在 `0.0.0.0:8080`，不是只绑 Tailscale 地址。Windows 上没有任何放行 Strata 或 python 的程序规则，入站只有 `strata-tailscale`（100.64.0.0/10）一条能进；局域网那块网卡是 Public 配置。从 Mac 不带密钥访问得到 401。
- Mac 上 `gpu.ps1 llm-chat`：密钥解析（`--show-key`）一次成功；一条中文提问生成 213 个 token 用 3.0 秒，约 70 token/秒（含读入提示词）；加上 SSH 取密钥，整条命令 5 秒。
- 用户在 Windows 上手动 `strata launch --stop` 和 `--preset aaa` 都正常（启动没有 `--start` 参数）。

## 实验数据搬到 Mac（2026-12-09）
- 用户定：Windows 上大体只留模型和运行环境，实验数据放 Mac。LoRA 训练环境和 whisper 环境保留（用户选保留，约 13GB），训练数据集也留在 Windows（不到 0.1GB）。
- 从 Windows 经 scp 只读复制了 `experiments/krea2`、`experiments/anime` 下被 git 忽略、又不属于运行环境的数据，共 72 项。两边按同一规则计数：1150 个文件、5,141,717,932 字节，完全一致。在 Mac 上用 `rsync --ignore-existing` 放进对应位置（没有冲突），git 状态没有新增。
- Windows 上的删除由 `setup-windows.ps1 -PruneData` 完成：移到回收站，不直接删除。只在待删集合恰好是 1060 个文件、5,077,210,261 字节（上面那批去掉 90 个未跟踪的数据集文件）时才执行，否则拒绝。

## 下一步
- 热启动下的单张耗时（预计约 4 秒）；refine 远程上传那条路径还没跑过真机。
- 空闲检测：用户在 Windows 前时一直读到 0 分钟，用户离开后能否读到正确的分钟数还没验证。
- 在外地用手机热点加代理复测一次，看是否退化成走中继。
- Windows 降级：停掉那边的心跳计划任务（NEXT 队列 3 那个卡死的心跳也要先结束），只保留模型服务。读抖音移植到 Mac 后，Windows 列可以整体标退役。
- `gpu.ps1 llm-start` 从冷启动到能响应要多久（还没测）。
- 用过去几天的 `merged.json` 对比 Strata 和云端模型的 triage 前 12 条，重合度高就给 `triage-leads.ps1`、`dispatch.ps1` 加 `strata` 选项。
