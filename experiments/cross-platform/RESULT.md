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
- 以上只证明脚本交给 macOS 的文本形状正确；真 Mac 的结果见下一节。

## 第一次 Mac 实测（2026-12-01）

环境：Apple 芯片 Mac，macOS（Darwin 27.2），Xcode 命令行工具里的 git 2.54.0，Homebrew 7.0.18，`brew install powershell` 装的 PowerShell 7.7.0（依赖 dotnet 11.0.100）。

- **装法变了**：Homebrew 已没有 `powershell` cask（只剩 `powershell@preview`），稳定版改成了 formula，要用 `brew install powershell`。git 来自 `xcode-select --install`，Homebrew 由用户自己装。
- `start.ps1`：通过，pwsh 7.7.0，建了 3 个技能符号链接，无问题。
- `test-platform.ps1`：13 项全过，本机识别为 `mac`。
- `notify.ps1 -Title test -Message hi`：osascript 返回 0，第二次发送时用户确认看到通知，系统没有要求额外授权。
- `schedule.ps1 -Install -DryRun`：生成的 plist 有效，但 `ProgramArguments` 和 PATH 用的是 `/opt/homebrew/Cellar/powershell/7.7.0/libexec/pwsh`。pwsh 启动时会把 `$PSHOME` 放到 PATH 最前面，所以 `Get-Command pwsh` 找到的是带版本号的副本，下次 `brew upgrade` 后心跳就会失效。**已修**：优先用 `/opt/homebrew/bin/pwsh`（或 `/usr/local/bin/pwsh`），写入 plist 的 PATH 去掉 `$PSHOME`。当晚经用户同意真装（`-Install`）：`launchctl bootstrap` 成功，RunAtLoad 首跑退出码 0，`.agent/heartbeat.jsonl` 记一行 `idle`（当时没有到期任务，也就没有派 agent）。撤回：`./tools/schedule.ps1 -Uninstall`。
- 其余测试：`test-discover`、`test-feedback`、`test-watch-releases`、`test-report-dates` 通过。另修两处在 Mac 上不成立的写法：
  - `heartbeat.ps1` 跳过大目录（`.venv`、`.hf`、模型目录、`node_modules`）的通配用的是反斜杠，Mac 上匹配不到，这些目录也会被算哈希。改成先把路径统一成 `/` 再匹配，Windows 上结果相同。`test-heartbeat` 期望的路径改为不分分隔符比较，修后 40/40 通过。
  - `check-docs.ps1` 会核对 DEPENDENCIES.md 里的 `%LOCALAPPDATA%\…\x.exe`，Mac 上必然报找不到。改成只在 Windows 核对，`test-check-docs` 对应那条也只在 Windows 跑。
- 当时只适用 Windows、没改的测试（2026-12-02 已移植，见下一条）：`test-dispatch`（假 agy 是 `agy.cmd`）、`test-knowledge`（调用 `powershell.exe`）、`test-notify`（检查 toast XML）、`test-start`（断言 Junction，用反斜杠拼路径，`[IO.File]::WriteAllText` 在 Unix 上不会转换 `\`）。要让 Mac 也能跑全套测试，得把这几个移植过来，已记入 NEXT。
- agent：这台 Mac 的 PATH 和预设位置都没有 claude、codex、agy，`quota.ps1` 显示三家都不可用，心跳在这台机器上派不出活。
- 2026-12-02 补装三家（都在 `~/.local/bin`，见 DEPENDENCIES）。`quota.ps1` 和 `dispatch.ps1` 原来直接调用 `agy`，改为经 `Get-AaaAgentExe` 找（Mac 上只有 PATH 里没有 agy 时才用 `~/.local/bin/agy`，测试放进 PATH 的假 agy 仍然优先）。三家额度都可读。`dispatch.ps1 -Agent agy -Kind code -Check` 实跑一个求和小任务：low 档首轮通过，23 秒，`-Check` 在 Mac 上经 pwsh 正常执行。同一任务派给 codex、claude 也都是 low 档首轮通过，各 12 秒。
- 2026-12-02 把四个测试移植到 Mac，Windows 上的检查一条没删：`test-start` 路径改用 `/`，链接类型按平台断言（Junction / SymbolicLink）；`test-notify` 在 Mac 上换成检查 osascript 文本的 4 项；`test-knowledge` 跨进程检查在 Mac 上用另起的 pwsh；`test-dispatch` 在 Mac 上用 sh 写的假 agy，开跑前核对 `Get-AaaAgentExe agy` 指向假 agy，否则中止。顺带发现并修了两处：
  - `start.ps1`：Mac 上技能改名后，旧符号链接成了失效链接，`Get-ChildItem -Directory` 列不出，永远删不掉。非 Windows 分支改为把符号链接也列出来，并按文件删除；Windows 分支不变。
  - `test-notify` 原有 bug：检查块里的 `$body` 实际取到的是 `Check` 函数自己的 `-Body` 参数（检查代码本身），Windows 上第一项其实是拿代码文本跟自己比，转义没测到。改成 `$script:body`，Mac 上单独验证了 XML 转义往返能还原原文，**Windows 上待实跑确认**。
  - 结果：Mac 上 11 个测试脚本全部退出码 0。
- 2026-12-02 两台机器同写日报的冲突：Windows 心跳不拉取时，看不到 Mac 已推送的当天日报，会再写一份。`heartbeat.ps1` 改为每次加锁后先 `git fetch` 上游，工作区干净且能快进时 `merge --ff-only`；不能快进（有本地改动或未推送的心跳提交）时不动工作区，只用 `git cat-file -e <上游>:reports/<日>.html` 判断远端是否已有，有就不派日报。`-Plan` 不 fetch，只读已有的远端引用。`test-heartbeat` 加 3 项（裸仓库模拟 GitHub、另一个克隆模拟另一台），换回旧版时其中 2 项失败，新版 43/43 通过。

## Mac 上第一次运行要做的

1. `xcode-select --install`（带 git），自装 Homebrew，`brew install powershell`（2026-12-01 起不再是 cask），`git clone https://github.com/zihaohe1206-cloud/AAA.git`。
2. `pwsh -NoProfile -File tools/start.ps1`，再 `pwsh -NoProfile -File tools/test-platform.ps1`。
3. `pwsh tools/notify.ps1 -Title test -Message hi`，看通知中心是否弹出（首次可能要在系统设置里允许「脚本编辑器」或终端发通知）。
4. `pwsh tools/schedule.ps1 -Install -DryRun` 看 plist；用户同意后再 `-Install`。
5. 把结果写回 CATALOG.md「平台可用性」，把「未测」改成实测结论。

## 撤回

改动都在这次提交里：`git revert <提交>` 即可恢复成只支持 Windows 的写法。
