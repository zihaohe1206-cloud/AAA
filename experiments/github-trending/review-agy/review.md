# `review.patch` 代码审查

已核对 ASCII 约束（两文件 diff 均仅含 ASCII）及 PS 5.1 基础语法。发现以下问题（按严重程度排序）：

### 1. [高 / 正确性] 去重口径与新排序口径冲突，压低爆发仓库排名
去重按原始星数保留最大期，排序却按日均星数（`Stars / days`）。若仓库同时上日榜（200/天）和月榜（1200/30=40/天），月榜覆盖日榜后得分从 200 跌至 40，反而排在 100/天 的日榜仓库之后。
```powershell
# tools/discover.ps1
if (!$repos.ContainsKey($row.Repo) -or $row.Stars -gt $repos[$row.Repo].Stars) { ... }
Sort-Object -Property @{ Expression = { $_.Stars / $days[$_.Period] }; Descending = $true }, Repo
```
建议：去重改为按同口径 `Stars / $days[Period]` 比较，或保留各期最高日均星数参与排序。

### 2. [高 / 测试] 测试未覆盖「按日均星数跨期排序」
测试中留存的两条仓库均为 `this month`（1234 vs 900），同除 30 后顺序与原始星数一致；即使 `$days` 写错或退回原始星数排序，测试依然通过。
```powershell
# tools/test-discover.ps1
if ($rows[0].Title -cne "Owner/repo: Caf${accent} & tools [+1234 stars this month]" -or
    $rows[1].Title -cne 'other/no-description [+900 stars this month]' ...
```
建议：增加一条日榜或周榜仓库（如 `50 stars today`，原始星数低于 900 但日均 50 > 30），断言其排在 `other/no-description` 之前。

### 3. [中 / 边界] `-GitHubTrendingSince` 为空时静默覆盖分片
传入 `''` 或 `@()` 时 `$periods` 为空，`$partOk`/`$partFail` 均为 0，不会触发 `all failed`，导致空结果覆盖已有分片。
```powershell
# tools/discover.ps1
$periods = @($GitHubTrendingSince -split ',' | ... | Select-Object -Unique)
if ($partFail -and !$partOk) { throw "all $partFail requests failed" }
```
建议：`$periods` 为空时直接 `throw`。

### 4. [中 / 测试] 未验证整源失败时的来源隔离
测试仅删了 `weekly` 测单期失败，且用 `Where-Object Source -eq 'GitHub Trending'` 过滤了其他来源，未验证所有 period 失败时其余来源仍正常产出。
```powershell
# tools/test-discover.ps1
$trendingHtml.Remove('weekly')
$rows = @(& $Collector @trendingArgs ... | Where-Object Source -eq 'GitHub Trending')
```

### 5. [低 / 边界与 5.1] 单数星数漏匹配 & 流读取假设
正则只匹配复数 `stars`，`1 star today` 会被静默丢弃（应为 `stars?`）；读取 `RawContentStream` 前未判空也未在 `CanSeek` 时将 `Position` 归零。
```powershell
# tools/discover.ps1
$stars = [regex]::Match($body, '(?is)>\s*([0-9][0-9,]*)\s+stars\s+(today|this week|this month)\s*</span>')
$reader = [IO.StreamReader]::new($response.RawContentStream, [Text.Encoding]::UTF8)
```
