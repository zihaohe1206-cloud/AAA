# 冒烟测试：Claude（无人值守，2026-11-29）

来源：inbox.md 的用户请求。执行者：Claude（Opus 5.5），无人值守模式。

## 1. git status 输出

本次会话里 PowerShell 工具可用，命令照常运行成功（在本文件写入之前执行）。原样贴出：

```
On branch main
Changes not staged for commit:
  (use "git add <file>..." to update what will be committed)
  (use "git restore <file>..." to discard changes in working directory)
	modified:   USER.md
	modified:   inbox.md

no changes added to commit (use "git add" and/or "git commit -a")
```

注意：`tools/heartbeat.ps1` 派 Claude 时传的是 `-ClaudeTools 'Read,Write,Edit,Glob,Grep,WebFetch,WebSearch'`，不含 shell。本次却有 PowerShell 工具，说明这次会话不是经心跳的那条 dispatch 参数启动的，或者 `dispatch.ps1` 没把工具白名单落实到 Claude 上。后来补测：同一会话里用 PowerShell 往 `runs/2026-11-29.md` 追加内容被拒绝，报错为「Permission to use PowerShell has been denied because Claude Code is running in don't ask mode」，改用 Edit 工具完成。所以白名单之外的工具仍出现在会话里，只是被权限模式按调用逐次拦截：只读的 `git status` 放行了，写入被拒绝。具体规则在哪里定的未核实（无人值守不改 `tools/`，已写进 NEXT 队列）。

## 2. tools/heartbeat.ps1 每个 tick 做了什么（三句话）

1. 先用纯 PowerShell 判断有没有到期的活，不花额度：按悉尼日期，当天日报还没写且已过 8 点，或者有当天没做完的日报任务，就算有活；否则取 inbox.md 里第一条未勾的 `- [ ]`，跳过已完成和已封顶（`MaxAttempts`/`MaxFailures`）的。没活就记一行 idle 退出，`-Plan` 只打印不执行。
2. 有活就加锁，按步骤推进并把每步记到 `.agent/state/<日期>.json`。日报的步骤是 sample → write → ledger → publish → commit → notify，inbox 的步骤是 run → mark → commit → notify。需要模型的那一步用 `quota.ps1` 挑 5 小时额度最多的可用 agent，带 `unattended.md` 提示词经 `dispatch.ps1 -Unattended` 唤醒，前后对 `tools/`、`.agents/`、`.git/hooks`、`.git/config` 做哈希，被改动就停下等人。
3. 收尾时只提交任务期间新变脏的路径（inbox.md 例外，总会提交），不推送，然后弹通知（23–7 点静默）。失败就累加次数，把断点写进 `runs/<日期>.md`；封顶后把 inbox 行标成 `[!]` 并弹一次通知，没额度则不计失败，下个 tick 再试。

## 未做的部分

无。两步都完成了。白名单和实际工具不一致的疑点已登记，留待用户或有人值守时核实。
