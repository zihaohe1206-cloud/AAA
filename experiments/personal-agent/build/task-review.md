# 任务：审查 personal agent 的心跳调度（只读，不改文件）

工作目录是仓库根。读：`tools/heartbeat.ps1`、`tools/test-heartbeat.ps1`、`tools/prompts/*.md`、`tools/dispatch.ps1`（尤其 `-Unattended`）、`inbox.md`、`USER.md`。背景见 `experiments/personal-agent/RESULT.md`。

heartbeat 会被 Windows 任务计划程序每 30 分钟在用户登录时运行，用户通常不在电脑前。找出**真实会发生的**问题，按严重程度排序，每条写：文件:行、触发条件（具体输入或状态）、后果、建议改法。重点：

1. 正确性：断点续跑、次数封顶、日期跨午夜（悉尼时区、夏令时）、锁、git 只提交本次改动的路径（`git status --porcelain` 解析：带空格或中文的路径、重命名）、提示词占位符替换、RESULT 行解析。
2. 无人值守的安全：被唤醒的 agent 能不能越出「只读网页、只写本项目文件」——比如 claude 的 `--permission-mode dontAsk` 加 `Write` 能否写到项目外，codex 沙箱和 agy `--sandbox` 的边界；inbox.md 里写的任务或网页里的注入能否让脚本本身做出危险动作（脚本会 `git commit` 和发布到桌面）。
3. 打扰：什么情况下会反复弹通知或反复叫醒 agent 浪费额度。

不要改任何文件，不要运行会叫醒 agent 的命令（`tools/heartbeat.ps1` 不带 `-Plan` 会真的派活）。可以运行 `pwsh -NoProfile -File tools/test-heartbeat.ps1` 和 `tools/heartbeat.ps1 -Plan`。只报告有把握的问题，不确定的单列「待验证」。结果写到 `experiments/personal-agent/build/review-agy.md`，中文，不超过 800 字。
