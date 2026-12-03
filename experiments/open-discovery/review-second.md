# 关键工具单次通审报告（open-discovery 改动）

审查范围：`tools/lead-key.ps1`、`tools/discover.ps1`、`tools/merge-leads.ps1`、`tools/triage-leads.ps1`、`tools/feeds.json`、`tools/heartbeat.ps1`、`tools/prompts/daily.md`、`tools/test-discover.ps1`（对照 `AGENTS.md`、`METHOD.md` 及现有测试 `tools/test-heartbeat.ps1`、`tools/test-knowledge.ps1`、`tools/test-feedback.ps1`、`tools/check-docs.ps1`）。

实测基线（macOS `pwsh` 7）：
- `tools/test-discover.ps1`：25/25 PASS（含 5.1 ASCII 检查）。
- `tools/check-docs.ps1`：PASS。
- `tools/test-knowledge.ps1` & `tools/test-feedback.ps1`：全部 PASS。
- `tools/test-heartbeat.ps1`：第 17 号检查因本次改动直接 FAIL（详见 H3）。

---

## 高严重度（High）

### H1. `tools/discover.ps1:332` — PowerShell 5.1 禁止在 `-Headers` 中设置 `User-Agent`，导致 `-Feeds` 全源崩溃
- **位置**：`tools/discover.ps1:332`
- **现象**：
  ```powershell
  $resp = Invoke-WebRequest -Uri $f.url -TimeoutSec 15 -UseBasicParsing -Headers @{ 'User-Agent' = 'AAA-Discovery/1.0' }
  ```
  在 Windows PowerShell 5.1（.NET Framework `HttpWebRequest`）中，`User-Agent` 是受限 HTTP 头，放进 `-Headers` 会直接抛出 `System.ArgumentException: The 'User-Agent' header must be modified using the appropriate property or method.`，导致 `Feeds` 下所有 11 个订阅源 100% 失败。
- **为何现有测试未发现**：`tools/test-discover.ps1` 通过 `ProxyCommand` 代理 mock 了 `Invoke-WebRequest`，没有真正触发 .NET Framework 的受限头校验。
- **修复建议**：改用 PS 5.1 和 PS 7 均支持的专用参数 `-UserAgent 'AAA-Discovery/1.0'`。

### H2. `tools/triage-leads.ps1:235-236` — Windows 跨平台 CLI 调用存在两处必现故障（`agy` 命令行超长、`claude` 空字符串参数被 PS 5.1 吞掉）
- **位置**：`tools/triage-leads.ps1:235-236`
- **现象**：
  1. **第 235 行（`agy`）**：`& $exe -p $prompt --model 'gemini-4-neon-low' ...` 直接把整批 prompt 塞进命令行参数。默认 `-ChunkSize 80`，每条 lead（title + 最多 240 字符 snippet + JSON 键）约 400–500 字符，加上 2.4 KB 前言，总长度可达 **34–42 KB**，超过 Windows `CreateProcess` 的 **32,767 字符**硬上限，在 Windows 上会直接抛出 `Win32Exception`（macOS `ARG_MAX` 较大所以本机未暴露）。
  2. **第 236 行（`claude`）**：`--tools ''` 在 Windows PowerShell 5.1 中调用原生程序时，空字符串参数会被 PS 5.1 静默丢弃，导致实际传给 `claude.exe` 的参数变为 `--tools --permission-mode dontAsk`，参数错位直接报错。
- **修复建议**：
  - `agy` 改用 stdin 传递（若 `agy` 支持）或把 prompt 写入 `$emptyDir` 中的临时文件，或显著降低 Windows 下的 chunk 字符预算（例如按字节/字符上限动态分块 <= 20 KB）。
  - `triage-leads.ps1` 若需兼容 PS 5.1，调用 `claude --tools ""` 时需在 PS 5.1 下传递转义空串 `'""'`（或显式注明调用 `claude` 分支要求 PS 7）。

### H3. `tools/heartbeat.ps1:692` — 更改 `discover.ps1` 调用参数破坏现有测试 `tools/test-heartbeat.ps1:461`
- **位置**：`tools/heartbeat.ps1:692`、`tools/test-heartbeat.ps1:461`
- **现象**：`heartbeat.ps1` 将传给 `discover.ps1` 的参数从 `Reddit = $true` 改为 `HNBroad = $true; Lobsters = $true; Feeds = $true; V2EXWide = $true; RedditWide = $true`，但 `tools/test-heartbeat.ps1:461` 中用于第 17 号检查的 mock `discover.ps1` 仍只声明旧参数列表，导致 `test-heartbeat.ps1` 的 `nested checkpoint wins...` 必现 `ParameterBindingException` 失败。
- **修复建议**：同步更新 `tools/test-heartbeat.ps1:461` 的 mock `discover.ps1` 参数签名，并补测 `triage-leads.ps1` 的心跳集成路径。

### H4. `tools/discover.ps1:329-370` + `tools/heartbeat.ps1:705-718` — 11 个外部 RSS/Atom 源任一波动即锁死 `last-sample.json` 检查点
- **位置**：`tools/discover.ps1:329-370, 602, 651`、`tools/feeds.json:1-13`、`tools/heartbeat.ps1:705-718`
- **现象**：`tools/feeds.json` 包含 11 个独立外部域名（含个人博客、OpenAI RSS、GitHub 第三方镜像 `Olshansk/rss-feeds`）。目前只要任意 1 个 feed 临时超时/403，`$partFail++` 会使 `Feeds` 进入 `partialSources`，进而使 `sample-summary.json` 的 `complete` 变为 `false`。在 `heartbeat.ps1` 中，`complete=false` 会阻止更新 `runs/last-sample.json`，并在次日跳过今日目录，导致采样窗口逐日无限拉长，且日报每天附带“采集未完整、不要前移 NEXT 截止”警告。
- **修复建议**：明确区分核心源失败与长尾订阅源单条波动（例如 `Feeds` 达到一定成功阈值如 >= 80% 仍允许推进检查点，或把不可达的单个 feed 仅记 warning / 单独字段而不阻断全局 `complete`）。

### H5. `tools/triage-leads.ps1:101-123, 244-262, 291-316` — `Extract-JsonArray` 脆弱且缺少覆盖率/空结果兜底，可写出空 `triaged.json`
- **位置**：`tools/triage-leads.ps1:101-123, 244-262, 291-316`、`tools/prompts/daily.md:3`
- **现象**：
  1. CLI 调用合并了 `2>&1 | Out-String`。一旦 stderr 输出含 `[` 的诊断日志（如 `[WARN] ...`），外层 `ConvertFrom-Json` 会失败（缺少像 `dispatch.ps1` / `heartbeat.ps1` `Read-AgentResponseText` 那样的平衡 `{...}` 扫描）；随后若无 code fence，`$t.IndexOf('[')` 到 `$t.LastIndexOf(']')` 会把日志或外层 JSON 的无关数组（如 `"permission_denials":[]`）截进来，导致解析失败。
  2. Code fence 正则 `(?s)\`\`\`(?:json)?\s*(\[.*\])\s*\`\`\`` 使用贪婪 `.*`，若响应包含多个代码块会跨块吞掉非 JSON 文本。
  3. **无覆盖率校验与空有效结果回退**：若模型在 80 条 chunk 中只返回 1 条、返回 `[]`、或全部返回幻觉 ID，`Extract-JsonArray` 仍视为成功（`$ok = $true`），既不重试也不触发 `rule-fallback`，最终写出 `"top": []` 的 `triaged.json`。而 `tools/prompts/daily.md:3` 仅检查 `triaged.json` 是否存在，未说明 `top` 为空时应退回 `merged.json`。
  4. 未检查 `claude`/`agy` 返回 JSON 中的 `is_error` / `status != 'SUCCESS'`（参考 `tools/dispatch.ps1:119-127`）。
- **修复建议**：复用平衡 `{...}` 提取外层 JSON + 检查错误字段；code fence 改为非贪婪 `.*?` 或按括号深度提取 JSON 数组；每个 chunk 验证合法且去重后的 ID 覆盖率（如 >= 70%），且当 `$batch.Count -gt 0` 但 `$validRows.Count -eq 0` 时强制回退 `rule-fallback`；并在 `daily.md` 补充 `triaged.json` 为空时退回 `merged.json` 的说明。

---

## 中严重度（Medium）

### M1. `tools/lead-key.ps1:12` — 含斜杠的 GitHub Release Tag 被截断，导致不同版本碰撞为同一 Key
- **位置**：`tools/lead-key.ps1:12`
- **现象**：
  ```powershell
  if ($hostName -eq 'github.com' -and $path -match '^/([^/]+)/([^/]+)/releases/tag/([^/]+)')
  ```
  Monorepo 常见带 `/` 的 tag（例如 `packages/cli/v1.0.0`、`@scope/pkg/v2.0`）。`([^/]+)` 只捕获第一段，导致 `packages/cli/v1.0.0` 和 `packages/cli/v2.0.0` 都映射到 `gh-rel:owner/repo@packages`，后续新版本会被误判为 `Known` 沉底。另外 URL 编码的 `%2F` 与字面 `/` 也会产生不同 key。
- **修复建议**：改为匹配 `/releases/tag/(.+?)/?$` 并对 tag 段做 `[uri]::UnescapeDataString(...)` 归一化。

### M2. `tools/discover.ps1:355, 362-367` — RSS 解析在带属性元素和常见时区缩写下会损坏字段或静默丢弃条目
- **位置**：`tools/discover.ps1:355, 362-367`
- **现象**：
  1. RSS 分支（362–367 行）直接用属性访问 `$item.title`、`[string]$item.link`、`[string]$item.description`，未像 Atom 分支那样用 `SelectSingleNode(...).InnerText`。当 RSS 节点带 XML 属性（如 `<title type="html">`、`<description type="text">`）时，PowerShell 返回的是 `XmlElement`，`[string]$item.title` 会变成字面量 `"System.Xml.XmlElement"`。
  2. `[string]$item.link` 未 `.Trim()`，若 RSS `<link>` 含换行缩进会污染 `Url`/`Project`。
  3. 第 355 / 364 行 `[DateTimeOffset]::Parse(..., InvariantCulture)` 不支持 RFC-822 中常见的北美时区缩写（`EST`、`EDT`、`PST`、`PDT`、`CST`、`UT`），遇到此类 RSS `pubDate` 会 `catch { continue }` 静默丢弃整条文章。
- **修复建议**：RSS 分支统一用 `SelectSingleNode(...).InnerText.Trim()`；日期解析前将常见 RFC-822 时区缩写映射为数字偏移（如 `EST -> -0500`、`PST -> -0800`、`GMT/UT -> +0000`）。

### M3. `tools/heartbeat.ps1:694-697` — 调用 `triage-leads.ps1` 未透传 `-Agent` 且缺少超时与失败残留清理
- **位置**：`tools/heartbeat.ps1:694-697`、`tools/triage-leads.ps1:204, 363-364`
- **现象**：
  1. 当 `heartbeat.ps1` 被显式传入 `-Agent claude`（包括本地调试或测试）时，第 695 行 `Invoke-Tool 'triage-leads.ps1' @{ Dir = $runDir }` 未透传 `-Agent`，`triage-leads.ps1` 仍按 `auto` 查询 `quota.ps1` 并可能唤醒其他 agent。
  2. `triage-leads.ps1` 内部直接调用外部 CLI 且无超时控制；若 CLI 挂起，`heartbeat.ps1` 会一直持有全局 Mutex 阻塞后续所有心跳 tick。
  3. `triage-leads.ps1:363-364` 写 `$outPath.partial` 无 `try/finally` 清理；若写盘中断，`runs/<date>/triaged.json.partial` 会留在目录里并被 `heartbeat.ps1:700` 扫进 `hostTouched` 提交进 Git。
- **修复建议**：当 `$Agent` 非空时透传给 `triage-leads.ps1`；为 `triage-leads.ps1` 外部 CLI 调用增加超时保护；写 `.partial` 时加 `try/catch` 失败清理。

### M4. `tools/discover.ps1:420-432, 567-568` — `-RedditWide` 去重前截断且全局 `$cap=60` 破坏版块均分
- **位置**：`tools/discover.ps1:420-432, 567-568`
- **现象**：
  1. 第 426–431 行先 `Select-Object -First 8` 再用 `$seenPid.Add(...)` 去重。如果最新 8 条长帖/外链与前面 Top 5 高赞重叠，该版块实际保留条数会缩水。
  2. 6 个版块最多产出 6 × 13 = 78 条，但第 568 行按 `TimeUtc` 降序全局截断为 `$cap = [math]::Max($take, 60)`。窗口早期的高赞精华帖会被窗口末尾高发帖量版块（如 `r/ClaudeAI`）的新帖挤掉，削弱了原有的按版块均分设计。
- **修复建议**：先过滤 `!$seenPid.Contains([string]$_.id)` 再 `Select-Object -First 8`；且对 `RedditWide` 放宽 `$cap`（如 `>= 80` 或按版块配额汇总）避免按时间截断掉早期高赞帖。

### M5. `tools/triage-leads.ps1:204` — 显式指定 `-Agent` 时绕过额度保护线
- **位置**：`tools/triage-leads.ps1:204-216`
- **现象**：只有 `-Agent auto` 会运行 `tools/quota.ps1` 检查 `usable`；当调用方显式传 `-Agent agy|claude|codex` 时，直接跳过额度检查开跑。这与 `AGENTS.md`（“每次分配前运行 `./tools/quota.ps1` 核对各家剩余额度……`usable` 为 False 的不派”）及 `dispatch.ps1` 默认开启 QuotaGuard 的原则不一致。
- **修复建议**：默认对显式 `-Agent` 也检查 `quota.ps1` 的 `usable`（不可用时回退 `rule-fallback` 或报错），必要时提供 `-NoQuotaGuard` 开关。

### M6. `tools/triage-leads.ps1:277` + `48-55` — `rule-fallback` 分数映射会丢弃未命中英文词表的官方博客/经验帖
- **位置**：`tools/triage-leads.ps1:48-55, 277`
- **现象**：`rule-fallback` 将 `merge-leads.ps1` 的 `Score` 线性映射到 0–5：`Round((Score + 2) * 5 / 8)`，而 `Select-ScoreTieredRoundRobin` 过滤掉所有 `score -lt 2` 的条目。官方博客或实战复盘若标题不含 `merge-leads.ps1` 的硬编码 `$Topic` 词（例如 `"Introducing new pricing"`），其 `RuleScore` 为 `1 - 1 - 2 = -2`，映射后为 `0`，在回退模式下会被直接丢弃；若整批候选普遍得分偏低，回退模式甚至可能输出空列表。
- **修复建议**：`rule-fallback` 对 `Feeds` / `KnownRepoUpdate` 给予保底分（如至少 2–3 分），或当 `Select-ScoreTieredRoundRobin` 结果不足 `$Limit` 时按 `RuleScore` 降序兜底补齐。

---

## 低严重度（Low）

### L1. `tools/heartbeat.ps1:1` — 文件头意外写入 UTF-8 BOM
- **位置**：`tools/heartbeat.ps1:1`
- **现象**：diff 显示 `#Requires -Version 7` 前多出了 UTF-8 BOM（`EF BB BF`），与仓库其他脚本及 `heartbeat.ps1:45` 自身的无 BOM UTF-8 约定不一致。

### L2. `tools/discover.ps1:328` — `feeds.json` 读取未指定 UTF-8 编码
- **位置**：`tools/discover.ps1:328`
- **现象**：`Get-Content -Raw -LiteralPath $FeedsFile` 在 Windows PowerShell 5.1 下默认用系统 ANSI 编码读文件。目前 `feeds.json` 为纯 ASCII，但日后若加入中文订阅源名称会在 5.1 下乱码。应改为 `[IO.File]::ReadAllText($FeedsFile, [Text.Encoding]::UTF8)`。

### L3. `tools/triage-leads.ps1:158-216` — 空池（0 条未见线索）仍会调用 `quota.ps1`
- **位置**：`tools/triage-leads.ps1:158, 204-217`
- **现象**：当 `merged.json` 中所有线索均 `Known = $true` 或 `leads` 为空时，`$batch.Count -eq 0`，但 `-Agent auto` 仍会先执行外部 `quota.ps1`（触发多条 CLI 查询），白白耗时数秒且在无额度时输出多余 warning。应将 `$batch.Count -gt 0` 判断提前到 `if ($Agent -eq 'auto')` 之前。

### L4. `tools/triage-leads.ps1:256-261` — Chunk 失败回退 `rule-fallback` 时未重置 `$usedAgent`
- **位置**：`tools/triage-leads.ps1:256-261, 340`
- **现象**：chunk 重试失败后 `$mode = 'rule-fallback'`，但 `$usedAgent` 仍保留原 agent 名（如 `'agy'`），写出 `"mode": "rule-fallback", "agent": "agy"`，与第 202/214 行 `"agent": "none"` 不一致。

### L5. `tools/triage-leads.ps1:86-91` — 补齐阶段的 tie-breaker 与主排序不一致
- **位置**：`tools/triage-leads.ps1:57-63, 86-91`
- **现象**：主排序包含 `known_repo_update` 和 `skills_only` 两个 tie-breaker，而第 86–91 行的余额补齐排序漏掉了这两项。

### L6. `tools/discover.ps1:335` — XML 解析未禁用内联 DTD
- **位置**：`tools/discover.ps1:335`
- **现象**：`[xml]$xmlDoc = $xmlText` 虽在现代 .NET 下默认不解析外部实体（`XmlResolver = null`），但未显式设置 `DtdProcessing = Prohibit`，对不可信第三方 RSS 建议用 `XmlReader` + `XmlReaderSettings { DtdProcessing = Prohibit }` 解析。

### L7. `tools/discover.ps1:227-229` — `-Sources` 互斥校验未覆盖 `-V2EXWide` / `-RedditWide`
- **位置**：`tools/discover.ps1:227-229`
- **现象**：`-Sources 'Show HN' -RedditWide` 不会报错也不会采集 Reddit，`-RedditWide` 被静默忽略。建议在注释中明确 `-V2EXWide`/`-RedditWide` 作为修饰开关的语义，或在未包含对应源时提示警告。

### L8. `tools/merge-leads.ps1:120-127` 与 `tools/knowledge.ps1:39` — 仅按 Release/Issue URL 入账的旧工具边界
- **位置**：`tools/merge-leads.ps1:120-127`、`tools/knowledge.ps1:39`
- **现象**：若某工具在 `ledger.jsonl` 中只记录过某条 `/releases/tag/v1` 或 `/issues/1` URL（未记录过 repo 根 URL），`lead-key.ps1` 新规则会让 `knowledge.ps1` 启动时将其重算为 `gh-rel:`/`gh-issues:` 而非 `gh:owner/repo`，后续新版本发布时 `KnownRepoUpdate` 会为 `$false`（且若有其他条目 `via` 指向旧 `gh:owner/repo` 可能断链）。建议验收时顺手核对现有 `ledger.jsonl` 中是否存在此类记录。

---

## 测试覆盖缺口汇总

除 `tools/test-heartbeat.ps1` 需修复的既有测试（H3）外，以下高风险路径目前完全无自动化测试覆盖：

1. **心跳集成**：`heartbeat.ps1` 调用 `triage-leads.ps1` 成功产出 `triaged.json` 并纳入 `hostTouched`/commit，以及 `triage-leads.ps1` 抛错时安全降级到 `merged.json` 不中断日报。
2. **`discover.ps1` 新开关**：`-V2EXWide`（3 节点去重、单节点失败为 `partial`）、`-RedditWide`（默认 6 版块、混合 Top-5 + 8 条长帖/外链及去重）、`-HNBroad`（`-HNBroadMinPoints`、宽源不被 `-Interest` 截断）、`-Feeds`（全源失败、畸形 XML、带属性 RSS 节点、RFC-822 时区缩写）。
3. **`lead-key.ps1` / `merge-leads.ps1` 边界**：带 `/` 的 release tag、`/pull/`、`/discussions/`、大写及 `.git` 后缀、同一 release 跨源合并与已入账 release 的 `Known`/`KnownRepoUpdate` 判定。
4. **`triage-leads.ps1` 核心路径**：
   - 空池（0 条未见线索）输出合法 `triaged.json`；
   - `Extract-JsonArray` 对外层 JSON、stderr 前缀、多代码块、空数组 `[]` 的处理；
   - 经 fake CLI 验证的多 chunk 拼接、chunk 失败重试与回退 `rule-fallback`；
   - 重复 ID、超界/非数字 score、非法 track、提示注入样例。
