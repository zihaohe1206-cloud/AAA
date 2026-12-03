# 关键工具单次通审（open-discovery 改动）

请对照 `AGENTS.md`、`METHOD.md`（尤其是 Windows PowerShell 5.1 / macOS PowerShell 7 跨平台规则、ASCII 限制、防提示注入、原子写盘、错误隔离与测试覆盖）对本次改动做一次彻底、挑剔的单次通审。

本次新增/修改的文件：
- `tools/lead-key.ps1`
- `tools/discover.ps1`
- `tools/merge-leads.ps1`
- `tools/triage-leads.ps1`（新增）
- `tools/feeds.json`（新增）
- `tools/heartbeat.ps1`
- `tools/prompts/daily.md`
- `tools/test-discover.ps1`

请直接读取上述改动文件（或参考 `experiments/open-discovery/review.patch`），重点审查：
1. **PowerShell 5.1 与 7 兼容性 & ASCII 规则**：是否引入了 5.1 跑不通的语法/API/编码/区域设置问题（例如日期解析、JSON 转换、管道语法、`Invoke-WebRequest` 参数）？
2. **数据正确性与边界条件**：
   - `lead-key.ps1` 的 `gh-rel:` / `gh-issues:` 与 `merge-leads.ps1` 的 `KnownRepoUpdate` 是否有 URL 大小写、分支名、斜杠或编码边界 bug？
   - `discover.ps1` 的 `-HNBroad`、`-Lobsters`、`-Feeds`、`-V2EXWide`、`-RedditWide` 是否在单源失败/空数组/网络超时/非零 `$LASTEXITCODE` 时表现正确？
   - `triage-leads.ps1` 的 JSON 提取、ID 校验、防提示注入、Chunk 失败回退、跨平台 CLI 路径和空池（0 条未见线索）处理有没有 bug？
3. **心跳与无人值守安全**：`heartbeat.ps1` 新增调用 `triage-leads.ps1` 和新开关后，是否会改变 `hostTouched` 追踪、触发额外报错或破坏现有测试/护栏？
4. **测试充分性**：有没有漏测的高风险路径？

将发现按严重度（高/中/低）列出，附精确文件路径和行号，写入你指定的审查报告文件。只写审查报告，不要修改任何代码文件。
