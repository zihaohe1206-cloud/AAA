# 任务：写 tools/notify.ps1（Windows 本地 toast 通知，不装模块）

工作目录是仓库根 C:\Users\18316\Desktop\AAA。先读 AGENTS.md「写脚本和命令的两个坑」和验收测试 tools/test-notify.ps1。

**tools/test-notify.ps1 是主导写好的规格，不要修改它。** 要在 `pwsh -NoProfile -File tools/test-notify.ps1` 和 `powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-notify.ps1` 下都通过。

## 要求

- 文件只含 ASCII（中文用 `\uXXXX` 或码点拼）。头部注释写用法和依据：personal agent 改造（2026-11-29）要在无人值守运行结束时通知用户本人；PowerShell 7 不能直接加载 WinRT，所以在 pwsh 下要转给 `powershell.exe` 执行；BurntToast 已归档，不用；不用 ntfy 这类第三方推送（内容会经第三方）。
- 参数：`-Title`（必填，但不要用 `[Parameter(Mandatory)]`：缺参时交互式宿主会弹提示卡住；改为在脚本里检查为空就 `throw`）、`-Message`、`-Link`（本地文件路径或 URL，点通知时打开）、`-DryRun`（只把要显示的 toast XML 打到标准输出，不显示）、`-AppId`（默认 Windows PowerShell 的 AUMID `{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe`）。
- toast XML：`<toast>` 下 `visual/binding template="ToastGeneric"`，第一个 `<text>` 是标题，第二个是正文；文字要 XML 转义。给了 `-Link` 时 `<toast activationType="protocol" launch="<文件 URI 或 URL>">`，本地路径转成 `([uri]$path).AbsoluteUri`。
- 在 pwsh 7 里运行时，把参数用 UTF-8 的 Base64 传给 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File <本脚本>` 的子进程（避免中文在跨进程时被代码页弄坏），子进程负责生成 XML、DryRun 输出或真正显示；退出码透传。
- 真正显示用 `[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]` 和 `Windows.Data.Xml.Dom.XmlDocument`。显示失败要报错并非零退出，不要静默。
- 测完后真的弹一次：`pwsh -NoProfile -File tools/notify.ps1 -Title 'AAA test' -Message 'notify.ps1 smoke test' -Link 'C:\Users\18316\Desktop\AAA\README.md'`，记下退出码。

## 不要做

不改其他文件，不提交 git，不装模块，不联网。完成后写 `experiments/personal-agent/build/notify-agy.md`：两种 shell 下测试输出末行、真弹那次的退出码、局限。
