# 收件箱

想让 agent 在你不在时做的事，写成一行 `- [ ] 要做什么`。`tools/heartbeat.ps1` 每 30 分钟看一次，一次只取最上面一条未勾的，按无人值守规则（只读网页、只写本项目文件，不装、不付、不发、不提交以外的 git 操作）做完后勾掉，在行尾写结果，并弹一条 Windows 通知。做不了的会写进 NEXT.md「待用户决定」。

在手机上：通过 Claude 应用的远程会话让 Claude 往这里加一行即可。

## 待办

- [x] 核对 USER.md 里每一条偏好：能否在 AGENTS.md、NEXT.md、runs/ 或 experiments/ 里找到用户原话或用户决定的出处。逐条列出处（文件:行）或写「未找到」，结果写到 experiments/personal-agent/user-audit.md，不要改 USER.md。 -- 2026-11-29 agy: 已逐条核对 USER.md 10 条偏好的出处（5 条找到、3 条部分找到、2 条仅见项目规则），结果写入 experiments/personal-agent/user-audit.md 并记入 runs/2026-11-29.md，未改 USER.md。
- [x] 冒烟测试：先运行 git status 把输出贴进 experiments/personal-agent/smoke-claude.md；再在同一文件用三句话写出 tools/heartbeat.ps1 每个 tick 做了什么。做不到的步骤照实写明原因。 -- 2026-11-29 claude: 冒烟测试两步都完成（git status 已贴、heartbeat 三句话已写，见 experiments/personal-agent/smoke-claude.md）；发现 Claude 会话里仍有 PowerShell（只读放行、写入被拒），已记入 NEXT 待核实
