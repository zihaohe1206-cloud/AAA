# 代码审查：`review.patch`

## 总体结论
- **ASCII 与 5.1 兼容**：两文件均为纯 ASCII；`-in`/`-notin`、`::new()` 与 UTF-8 `RawContentStream` 在 Windows PowerShell 5.1 均可用。
- **重构影响**：`$snapshotSources` 与原 `GitHub Trending` / `skills.sh Trending` 判断等价，未改变另两个来源的排序与时间格式行为。

## 问题（按严重程度）

### 中：JSON-LD 解析未隔离单个标签错误，易被无关标签中断
- **代码**（`tools/discover.ps1` `ConvertFrom-TrendshiftHtml`）：
  ```powershell
  $list = ConvertFrom-Json -InputObject $scriptTag.Groups[1].Value
  if ($list.'@type' -ne 'ItemList' -or $list.url -notin 'https://trendshift.io', 'https://trendshift.io/') { continue }
  ```
- **问题**：若 `ItemList` 前出现空或损坏的 `application/ld+json` 标签（PS 5.1 中空串直接触发 `ConvertFrom-Json` 的非空参数校验异常），会立即抛错并跳过后续有效标签；若标签顶层为 JSON 数组，`$list.'@type' -ne 'ItemList'` 会按数组过滤而非标量比较。
- **改法**：跳过空白并捕获解析异常，再按数组遍历：
  ```powershell
  $raw = $scriptTag.Groups[1].Value
  if ([string]::IsNullOrWhiteSpace($raw)) { continue }
  try { $nodes = @(ConvertFrom-Json -InputObject $raw) } catch { continue }
  foreach ($list in $nodes) {
      if ($list.'@type' -ne 'ItemList' -or $list.url -notin 'https://trendshift.io', 'https://trendshift.io/') { continue }
      ...
  }
  ```

### 低：`$snapshotSources` 定义在引用它的 `New-Lead` 之后
- **代码**（`tools/discover.ps1`）：`New-Lead` 内使用 `$Source -in $snapshotSources`，但 `$snapshotSources` 在函数定义之后才赋值。
- **问题**：当前因调用晚于赋值可运行，但与 `$start`/`$end` 不一致，若日后提前调用或单测 `New-Lead` 会静默失效。
- **改法**：将 `$snapshotSources = @('GitHub Trending', 'skills.sh Trending', 'Trendshift')` 移至 `New-Lead` 之前（`$start`/`$end` 旁）。

### 低：测试未覆盖多 JSON-LD 标签过滤
- **代码**（`tools/test-discover.ps1`）：fixture 仅有一个有效 `ItemList` 标签，未测 `@type`/无效标签跳过逻辑。
- **改法**：在有效标签前加一个非 `ItemList`（及损坏/空）`ld+json` 标签，断言仍能解析出两条记录。
