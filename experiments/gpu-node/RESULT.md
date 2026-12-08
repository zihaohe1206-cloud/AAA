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

## 下一步
- 热启动下的单张耗时（预计约 4 秒）；refine 远程上传那条路径还没跑过真机。
- 空闲检测：用户在 Windows 前时一直读到 0 分钟，用户离开后能否读到正确的分钟数还没验证。
- 在外地用手机热点加代理复测一次，看是否退化成走中继。
- Windows 降级：停掉那边的心跳计划任务（NEXT 队列 3 那个卡死的心跳也要先结束），只保留模型服务。读抖音移植到 Mac 后，Windows 列可以整体标退役。
- 大语言模型：Strata 或 llama.cpp 开兼容 OpenAI 的接口，同样只监听 Tailscale 地址，加进 `gpu.ps1`。
