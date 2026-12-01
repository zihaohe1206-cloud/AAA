# Windows 与 macOS 共用一套代码

2026-12-01，Claude（主导）。用户问要单独做 Mac 版还是做兼容，选了兼容，并把仓库推到公开的 GitHub 仓库 `zihaohe1206-cloud/AAA`，作为两台机器的同步点。

## 决定

- 不分叉。PowerShell 7 官方支持 macOS，项目的大部分逻辑（采样、合并、账本、日报）与平台无关；分成两份会让账本、知识和技能各走各的，违背「搜到的东西反哺自己」的立意。
- 平台差异只放在 `tools/platform.ps1`：`Get-AaaPlatform`、`Get-AaaAgentExe`、`New-AaaDirLink`、`Get-AaaLinkTarget`。通知和定时任务的 Mac 分支分别写在 `notify.ps1`（osascript）和 `schedule.ps1`（launchd）开头。
- `ledger.jsonl` 设 `merge=union`（`.gitattributes`）：两台各自追加的行合并时都保留；`knowledge.ps1` 按线索键取最新一行，重复行只算一次。
- 能力在哪个平台可用登记在 CATALOG.md「平台可用性」。

## 验证

- `tools/test-platform.ps1`：在 Windows 上 pwsh 7 和 5.1 都全部通过。用 `AAA_PLATFORM=mac` 走 Mac 分支：通知生成的 AppleScript 引号转义正确；launchd plist 能被解析为 XML，带齐 Label、ProgramArguments、StartInterval（1800）、RunAtLoad、EnvironmentVariables。
- 原有的 `test-start`、`test-dispatch`、`test-notify`、`test-discover`、`test-check-docs` 在两个 shell 下重跑（结果见当日提交说明）。
- **没在真 Mac 上跑过。**以上只证明脚本交给 macOS 的文本形状正确，不证明 macOS 接受它。

## Mac 上第一次运行要做的

1. `brew install --cask powershell git`，`git clone https://github.com/zihaohe1206-cloud/AAA.git`。
2. `pwsh -NoProfile -File tools/start.ps1`，再 `pwsh -NoProfile -File tools/test-platform.ps1`。
3. `pwsh tools/notify.ps1 -Title test -Message hi`，看通知中心是否弹出（首次可能要在系统设置里允许「脚本编辑器」或终端发通知）。
4. `pwsh tools/schedule.ps1 -Install -DryRun` 看 plist；用户同意后再 `-Install`。
5. 把结果写回 CATALOG.md「平台可用性」，把「未测」改成实测结论。

## 撤回

改动都在这次提交里：`git revert <提交>` 即可恢复成只支持 Windows 的写法。
