# Heartbeat 调度审查

1. **严重/安全-改脚本提权** `heartbeat.ps1:135,182,227,230`、`dispatch.ps1:84,88,91`
触发：网页注入或 `inbox.md` 让 agent 改 `tools/*.ps1` 或 `.git/hooks/*`。后果：后续在沙箱外执行 `knowledge.ps1`/`publish-report.ps1`/`git commit` 逃逸提权。改法：唤醒前后校验 `tools/` 哈希，变动即中止；`git` 加 `-c core.hooksPath=NUL`。

2. **高/安全-CLI 越界** `dispatch.ps1:83-88`、`heartbeat.ps1:136`
触发：注入诱使 `claude` 用 `Write/Edit` 写项目外，或开网 `codex` 读本机敏感文件外发。后果：越出只写本项目边界。改法：`claude` 限写路径；`codex` 拆只读联网与断网写入。

3. **高/正确性-中文路径漏提交** `heartbeat.ps1:60,180`
触发：默认 `core.quotepath=true`，`publish-report.ps1:61` 产 `桌面留存` 或中文/删除/重命名文件。后果：八进制转义串被 `Test-Path` 丢弃，中文与删除漏交，重命名留旧路径。改法：用 `git -c core.quotepath=false status --porcelain=v1 -z` 按 NUL 解析并去 `Test-Path`。

4. **中/打扰-阻塞待办跨日重跑** `heartbeat.ps1:40,77,84-90`
触发：待办封顶但 `inbox.md` 仍 `- [ ]`，悉尼 00:00 切新状态文件。后果：次日归零天天跑 2 次并弹窗，卡住后续待办。改法：`inbox` 状态跨日持久化或自动标阻塞。

5. **中/正确性-采样重试丢窗** `heartbeat.ps1:205-211`
触发：`discover-hn.json` 写出后在后续源或 `merge-leads.ps1` 失败。后果：重试选中当日文件，`$since` 缩成 30 分钟并覆盖，丢整天候选。改法：查上次时排除当日 `$runDir`。

6. **中/正确性-RESULT 解析错** `heartbeat.ps1:143-144`
触发：JSON 日志含 `\`/`"` 被截断；或未输出 `RESULT:` 误匹配提示词中 `RESULT: NOTHING`。后果：摘要残缺或误判失败重跑。改法：先解 JSON 文本再匹配 `(?m)^RESULT:\s*(.+)$`。

7. **中/打扰-缺额度罢工与静默错时** `heartbeat.ps1:110,125,260-265`
触发：三家缺额度 3 tick；或 22:50 启动 23:15 结束。后果：额度恢复后仍全天罢工弹窗；静默时段仍弹窗。改法：缺额度不计失败；`Send-Toast` 取当前悉尼时间。

8. **低/正确性-锁死锁** `heartbeat.ps1:101-106,201,269`
触发：锁损坏、106–201 抛错或 PID 4h 内复用。后果：永久阻塞或跳过 4h。改法：锁进 `try/finally`，校验进程名，损坏覆盖。

## 待验证
- `claude --permission-mode dontAsk` 是否继承全局 `settings.json` 的 `allow`。
- `agy --sandbox` 在 Windows 下项目外读取边界。
- 沙箱无法起 MSIX `pwsh.exe`，未实跑 `test-heartbeat.ps1` 与 `-Plan`。
