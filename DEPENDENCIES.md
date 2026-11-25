# 公共依赖登记

安装规则见 [AGENTS.md](AGENTS.md)。这里只登记本项目安装或明确依赖的公共程序。

| 依赖 | 版本与位置 | 用途 | 安装 | 验证 | 卸载 |
| --- | --- | --- | --- | --- | --- |
| PowerShell 7 | 7.7.0，当前用户 MSIX，`%LOCALAPPDATA%\Microsoft\WindowsApps\pwsh.exe`，2026-11-25 | 运行采样、盘点、发布脚本 | `winget install --id Microsoft.PowerShell -e --source winget` | `powershell -NoProfile -ExecutionPolicy Bypass -File tools/start.ps1` | `winget uninstall --id Microsoft.PowerShell -e` |
