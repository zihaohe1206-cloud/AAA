# tools/notify.ps1 实现与验收记录（agy）

## 测试结果

- `pwsh -NoProfile -File tools/test-notify.ps1`
  - 退出码：0
  - 输出末行：`all 5 checks passed`
- `powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-notify.ps1`
  - 退出码：0
  - 输出末行：`all 5 checks passed`

## 真弹冒烟测试

命令：

```powershell
pwsh -NoProfile -File tools/notify.ps1 -Title 'AAA test' -Message 'notify.ps1 smoke test' -Link 'C:\Users\18316\Desktop\AAA\README.md'
```

- 退出码：0

## 局限

1. **依赖交互式桌面会话与系统通知设置**：在无桌面会话（如服务/锁屏/某些远程会话）或系统开启「勿扰模式 / 专注助手」时，`CreateToastNotifier($AppId).Show($toast)` 可能静默不弹出横幅（只进通知中心或被抑制），脚本层面无法感知用户是否实际看到。
2. **PowerShell 7 需跨进程跳到 Windows PowerShell 5.1**：`pwsh` 每次调用都要拉起一次 `powershell.exe` 子进程，有少量启动开销；在无法启动 `pwsh` 或 `powershell.exe` 的受限沙箱里会失败。
3. **默认 AUMID 绑定 Windows PowerShell**：通知来源显示为「Windows PowerShell」，且要求该 AUMID 在系统中已注册（Win10/11 默认存在）。
4. **`-Link` 路径要求可被 `[uri]` 解析**：传绝对路径或带 scheme 的 URL 正常；如果传入相对路径，需要先转绝对路径再传给 `-Link`。
