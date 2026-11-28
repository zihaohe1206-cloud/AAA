# 代码审查

1. **[严重] 越界写桌面，违反需求与安全边界**
   - `tools/read-douyin.ps1`: `Copy-Item (Join-Path $OutDir "$id.json") ([Environment]::GetFolderPath('Desktop')) -Force`
   - 违反 `SPEC.md`（只写 `-OutDir` 和临时目录）和 `AGENTS.md`（不动项目外文件）。应删除。

2. **[高] 5h 额度窗口边界错误，漏检缺窗**
   - `tools/codex-quota.ps1`: `$has5h = @($windows | Where-Object { $_.windowDurationMins -le 10080 }).Count -gt 0`
   - 周窗口为 `>= 10080`，误用 `-le` 使 10080 分钟周窗口同时满足 `$has5h`，缺 5h 窗口时不报错。应改为 `-lt 10080`。

3. **[高] 引入非 ASCII 字符，破坏 5.1 规范与测试**
   - `tools/dispatch.ps1`: `# 2 quota stop, 3 check tampered (验收被改).`
   - 该文件在 `test-discover.ps1` 的 5.1 ASCII 检查名单中，中文注释会导致测试失败。应删去中文。

4. **[中] `modal_id` 重试未按帖子 ID 命名文件**
   - `tools/read-douyin.ps1`: `$id = if ($post.url -match '/(note|video)/(\d+)') { $Matches[2] } else { $session }`
   - 重试走 `jingxuan?modal_id=<id>` 时不匹配此正则，会退回随机 `$session`，不符合 `SPEC.md`。应同时匹配 `modal_id=(\d+)`。

5. **[中] PS 5.1 下 `npm ci` stderr 会触发终止错误**
   - `tools/read-douyin.ps1`: `& npm ci --prefix $pkg --no-audit --no-fund 2>&1 | Write-Verbose`
   - 在 `$ErrorActionPreference = 'Stop'` 下，5.1 会因 npm 的 stderr 警告直接中止；应临时改为 `Continue`。另注释 `# PowerShell 7.` 与需求不符。

6. **[低] `Get-CheckGuard` 分词与路径处理脆弱**
   - `tools/dispatch.ps1`: `foreach ($t in ($Check -split '[\s''"]+' ...)) { $p = Join-Path $Dir $t; if (Test-Path -LiteralPath $p ...)`
   - 绝对路径、带空格路径或粘连 `;` 的文件名会漏检；5.1 下 token 含 `|`、`>` 时 `Test-Path` 可能在 `Stop` 模式下抛异常。
