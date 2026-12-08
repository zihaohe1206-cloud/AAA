发现 1 个真实问题：

1. **定向重跑合并 `sample-summary.json` 时丢失旧 `partialNotes`**（`tools/discover.ps1` 第 699–726 行）：
   当传入 `-Sources` 定向重跑并合并已有 `sample-summary.json` 时，`$sumSucceeded` / `$sumPartial` / `$sumFailed` 都会保留未重跑源的旧状态，但第 726 行直接写入本次的 `@($partialNotes | Select-Object -First 20)`，未合并 `$oldSum.partialNotes`。若先前 `Reddit` 为 partial 并记录了 `partialNotes`，随后定向重跑其他源（如 `-Sources HackerNews`），合并后 `partial` 仍含 `Reddit`，其 `partialNotes` 却被空数组覆盖而丢失。建议在合并分支中过滤掉属于 `$retried` 源的旧 `partialNotes` 后再与本次 `$partialNotes` 拼接。

其余检查项（PS 5.1 兼容、ASCII、`$partialNotes` 作用域、重试后 `$posts` 状态及 `ConvertTo-Json` 数组序列化）均无问题。
