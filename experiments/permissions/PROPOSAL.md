# 提案：把“自由实验”需要的权限写成规则文件（待用户应用）

依据：[Ethan 的 27 天多 agent 复盘](https://ethanflow.com/writing/what-broke-ai-agent-team/)——“把权限当成你写的文件，而不是一路点过去的弹窗”；他让 agent 改这个文件会被拦为自我修改，每次变更都由他本人在终端执行。本站 2026-11-27 的同类卡点：

- 无头 Claude 子会话：`Bash(npx remotion:*)` 在 Windows 不匹配 PowerShell 工具，渲染全被挡；改成 `PowerShell(...)` 后才通（见 [Remotion 记录](../video-remotion/RESULT.md)）。
- 盲评用的无头 Claude 想用 `gh api` 查仓库，被挡后就不开页面了，只看标题打分，结果作废。
- 主会话下载运行 Lockward 发布包被自动模式分类器拒绝——这类判断不该靠规则放开，保留。

Claude 不能修改自己的权限设置，所以这里只起草，不应用。

## 建议加到项目 `.claude/settings.json` 的 `permissions.allow`

只放本项目自由实验反复用到、且只读或只写本仓库的命令：

```json
{
  "permissions": {
    "allow": [
      "PowerShell(pwsh -NoProfile -File ./tools/*)",
      "PowerShell(./tools/*)",
      "PowerShell(yt-dlp:*)",
      "PowerShell(ffprobe:*)",
      "PowerShell(ffmpeg:*)",
      "PowerShell(npx remotion:*)",
      "PowerShell(git status:*)",
      "PowerShell(git diff:*)",
      "PowerShell(git log:*)",
      "WebFetch"
    ]
  }
}
```

不建议放开：下载并执行陌生二进制、`git push`、改 ACL（如 Codex 沙箱的 `icacls /reset`）、任何登录与付款。

## 怎么应用、怎么撤回

用户在自己的终端里编辑 `C:\Users\18316\Desktop\AAA\.claude\settings.json`（没有就新建）并粘贴上面的 `permissions` 段；撤回就删掉这些行。也可以在终端运行 `claude` 后用 `/permissions` 逐条添加。
