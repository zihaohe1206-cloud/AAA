# 文档与代码漂移审查报告（`METHOD.md` / `SOURCES.md` vs `tools/`）

审查范围：对比 `METHOD.md`、`SOURCES.md` 中关于本机脚本行为、默认参数、流程与平台的描述，逐项核对 `tools/` 下对应脚本的实际源码（只读核查，未修改任何现有仓库文件）。

---

## 总览

共发现 **12 项**文档与代码不一致的漂移项，按所属文档与影响类型汇总如下：

| 编号 | 文档来源 | 对应脚本 | 漂移摘要 |
| --- | --- | --- | --- |
| D01 | `METHOD.md` L77 | `tools/quota.ps1` | 后半段残留旧描述称 agy 套餐“显示 unknown”，与前文及代码不符 |
| D02 | `METHOD.md` L77 | `tools/quota.ps1` | Claude 与 Codex 的实际调用子命令/参数与文档描述不一致 |
| D03 | `METHOD.md` L77 | `tools/quota.ps1` | 套餐未知（`subscribed=$null`）不阻断派活；Codex 免费版实际由 `no-plan` 阻断 |
| D04 | `METHOD.md` L78 | `tools/dispatch.ps1`、`tools/test-dispatch.ps1` | 额度守卫已覆盖三家（含 Claude），且额度停手分支已在单测中覆盖 |
| D05 | `METHOD.md` L80 | `tools/dispatch.ps1` | `-Web` 开关不仅对 Codex 生效，也对 Claude 生效 |
| D06 | `METHOD.md` L11 | `tools/discover.ps1` | 宽源跳过 `-Interest` 2/3 截断与 `$take` 封顶；YouTube/HN 反而仍被 `-Interest` 二次过滤 |
| D07 | `METHOD.md` L11 | `tools/watch-releases.ps1` | 监控范围除 `parked` 外还包含 `adopted`（且默认仅查 7 天内 `gh:*`） |
| D08 | `METHOD.md` L77 | `tools/platform.ps1` | `Get-AaaAgyAccessToken` 过期判定有 1 分钟提前量 |
| D09 | `SOURCES.md` L32 | `tools/triage-leads.ps1` | “无工具”仅对 Claude 生效（`--tools ''`），agy 与 Codex 未显式禁工具 |
| D10 | `SOURCES.md` L32 | `tools/discover.ps1` | V2EX 正文摘要与 Reddit `selftext` 摘要在非 Wide 模式下同样提取 |
| D11 | `SOURCES.md` L24, L26 | `tools/discover.ps1` | 默认三源中的 HN 实为 Show HN；YouTube 7 天硬限制、`age<=1` 阈值及 `-Interest` 二次裁剪未说明 |
| D12 | `METHOD.md` L10 / `SOURCES.md` L10, L16 | `tools/read-video.ps1`、`tools/read-douyin.ps1` | 未注明 Windows 硬编码限制（macOS 下 whisper 转写与浏览器自动探测失败） |

---

## 一、`METHOD.md` 漂移项明细

### D01：`quota.ps1` 中 agy 套餐字段描述残留旧版本（文档内部及与代码双重矛盾）
- **文档位置**：`METHOD.md` L77
  > “套餐：claude 读 `claude auth status` 的 subscriptionType，codex 读额度回复的 planType，**agy 不提供套餐字段，显示 unknown**。”
- **代码位置**：`tools/quota.ps1` L145–L146、L150–L176
- **具体差异**：
  实际代码中 agy 并不会一律显示 `unknown`：先按窗口推断（同时存在 `5h` 与 `weekly` 窗口记为 `paid-5h-window`，仅有 `weekly` 记为 `free`，仅在缺少 Gemini 组或读取失败时保持 `unknown`）；在未传 `-NoAgyTier` 且能从 Mac 钥匙串读到未过期 OAuth 令牌时，还会调用 `loadCodeAssist` 用 `paidTier.id` 覆盖（如 `g1-pro-tier`、`g1-ultra-tier`，`free-tier` 映射为 `free`）。该旧句与 L77 前半段的新增说明及实际代码均矛盾。

### D02：`quota.ps1` 对 Claude / Codex 的实际调用参数与文档不符
- **文档位置**：`METHOD.md` L77
  > “它分别调用 `claude -p /usage`、`./tools/codex-quota.ps1` 和 `agy -p /usage --output-format json`”
- **代码位置**：`tools/quota.ps1` L78–L82、L96、L109
- **具体差异**：
  - 对 Claude：脚本先调用 `claude auth status` 检查登录与套餐，随后在未判定为免费/未登录/API key 时调用 `claude -p /usage --output-format json`（并非不带 `--output-format json` 的 `claude -p /usage`）。
  - 对 Codex：脚本实际调用 `& codex-quota.ps1 -Json`（带 `-Json` 开关以获取包含 `plan` 与 `windows` 的 JSON 对象）。

### D03：`quota.ps1` 中“套餐读不到”的放行行为及 Codex 免费版阻断原因漂移
- **文档位置**：`METHOD.md` L77
  > “先确认各家套餐还在续，只给有套餐的派活……有付费套餐的再按上面的 10 / 25 判定，读不到的按不够处理”
  > “codex 免费版（2026-12-03 用户未续费后）只有一个 30 天窗口，没有 5 小时和周窗口，所以 `usable` 为 False，不派活。”
- **代码位置**：`tools/quota.ps1` L32–L36、L111、L186–L189
- **具体差异**：
  1. 当套餐为 `unknown`（读不到套餐）时，`Test-Subscribed` 返回 `$null` 而非 `$false`。L188 的判定顺序为 `if ($sub -eq $false) { 'no-plan' } elseif ($null -eq $h -or $null -eq $w) { 'unreadable' } ...`，因此若套餐未知但 5h/week 额度可读且达标，`usable` 仍为 `$true`、`why = 'ok'`，不会因套餐不可读而拒派。
  2. Codex 免费版（`planType = 'free'`）在现行代码中会先命中 `$sub -eq $false`，直接以 `subscribed = $false`、`why = 'no-plan'` 判为 `usable = $false`（即使有窗口也会被拦下，而非因缺少 5h/week 窗口进入 `unreadable`）。

### D04：`dispatch.ps1` 额度守卫遗漏 Claude，且“额度停手分支未测”已过时
- **文档位置**：`METHOD.md` L78
  > “每次尝试前查 **Codex/agy** 额度，过线就停，逐次记 `dispatch.jsonl`。”
  > “三家升档路径冒烟已过；**额度停手分支未测**。”
- **代码位置**：`tools/dispatch.ps1` L8–L9、L53–L73；`tools/test-dispatch.ps1` L168–L171、L242–L251
- **具体差异**：
  1. `dispatch.ps1` 的 `Test-Quota` 实际覆盖 **全部三家**：`codex` 调 `tools/codex-quota.ps1 -Min5h 10 -MinWeek 25`；`claude` 调 `tools/quota.ps1 -Agent claude -Min5h 10 -MinWeek 25 -Json` 并检查 `usable -eq $true`；`agy` 调 `agy -p /usage --output-format json` 检查 `h5 >= 0.10 -and week >= 0.25`。
  2. `tools/test-dispatch.ps1` 已包含针对 `agy`（L168–L171，`usagedown` 返回 exit 2 / `quota-stop`）和 `claude`（L242–L251，`5h:5` 返回 exit 2 / `quota-stop`）的额度停手单元测试。
  3. 附注流程细节：`dispatch.ps1` 对 `codex` 与 `agy` 的守卫未经过 `quota.ps1` 的 `Test-Subscribed` / `loadCodeAssist` 套餐核对，与 `claude` 路径略有不对称。

### D05：`dispatch.ps1` 的 `-Web` 开关同样作用于 Claude
- **文档位置**：`METHOD.md` L80
  > “要 Codex 读网页时加 `-Web`（实时搜索 + 沙箱网络）。”
- **代码位置**：`tools/dispatch.ps1` L26–L28、L106、L113
- **具体差异**：
  `-Web` 不仅给 Codex 加上 `--search` 与 `-c sandbox_workspace_write.network_access=true`，在 `-Agent claude` 时也会将 `WebFetch,WebSearch` 追加进 `--tools` 与 `--allowedTools`（默认 `-ClaudeTools` 为 `Read,Write,Edit,Glob,Grep`，不含联网工具）。

### D06：`discover.ps1` 的每源预算、`-Interest` 2/3 截断与 YouTube/HN/Reddit 行为与文档不符
- **文档位置**：`METHOD.md` L11
  > “时间抽样用 `./tools/discover.ps1 -Interest 词,词`：每源预算是 `-Limit`（默认 12）乘窗口天数，标题命中的条目最多优先占三分之二，其余按时间补位，留给没想到的方向；Reddit 先按版块平分、版块内按赞取，YouTube 与 HN 普通帖本身就是按检索词取的”
- **代码位置**：`tools/discover.ps1` L207、L463–L500、L631–L640
- **具体差异**：
  1. 宽源（`HN Broad`、`Lobsters`、`Feeds`、开启 `-V2EXWide` 时的 `V2EX`、开启 `-RedditWide` 时的 `Reddit`）被标记为 `$isWideSource`，**完全不走 `-Interest` 的 2/3 标题命中截断**，且上限 `$cap` 并非单纯 `$take`：`HN Broad`/`Lobsters`/`Feeds`/`V2EXWide` 为 `max($take, 60)`，`RedditWide` 为 `max($take, $sorted.Count)`。
  2. `YouTube` 与 `HN`（`-HNStories`）**不在** `$isWideSource` 列表中。因此只要命令行同时传入 `-Interest`，二者在按检索词取回后**仍会被 `-Interest` 的 2/3 标题前缀匹配 + 1/3 时间补位二次过滤**，并非“本身按检索词取就不受 `-Interest` 2/3 过滤影响”。
  3. 启用 `-RedditWide` 后，Reddit 不再按 `$take / $subs.Count` 平分名额并纯按赞取，而是每版块各保留 `5 * winDays` 高赞帖 + `8 * winDays` 长文（`selftext >= 200` 字符）或外链帖。

### D07：`watch-releases.ps1` 监控范围包含 `adopted`，不仅限于“搁置项目”
- **文档位置**：`METHOD.md` L11
  > “`./tools/watch-releases.ps1` 查搁置项目的新版本是否满足重看条件。”
- **代码位置**：`tools/watch-releases.ps1` L6、L17、L24
- **具体差异**：
  脚本实际筛选的是 `ledger.jsonl` 中 `key -like 'gh:*'` 且 `status -in 'parked', 'adopted'` 的项目（同时监控**搁置**与**已采用**的 GitHub 仓库），并且默认仅输出最近 `-Days 7` 天内发布的 `releases/latest`。

### D08：`Get-AaaAgyAccessToken` 过期判定存在 1 分钟缓冲
- **文档位置**：`METHOD.md` L77
  > “令牌由 `platform.ps1` 的 `Get-AaaAgyAccessToken` 从 Mac 钥匙串（服务 gemini、账户 antigravity）读出，过期就放弃，不自行刷新”
- **代码位置**：`tools/platform.ps1` L77
- **具体差异**：
  代码判定条件为 `[DateTimeOffset]::Parse([string]$t.expiry) -le [DateTimeOffset]::Now.AddMinutes(1)`，即在过期前 1 分钟内即提前放弃返回 `$null`，而非等到严格过期。

---

## 二、`SOURCES.md` 漂移项明细

### D09：`triage-leads.ps1` 的“无工具”描述仅对 Claude 成立
- **文档位置**：`SOURCES.md` L32
  > “合并后再跑 `triage-leads.ps1` 对未见池做低档位**无工具** JSON 批量语义粗分（0–5 分、ID 校验、防注入上报、分档轮询上限与跨平台实体自动提取），输出 `triaged.json`”
- **代码位置**：`tools/triage-leads.ps1` L13、L120–L210、L573–L577
- **具体差异**：
  1. 只有 `claude` 显式传入了 `--tools ''` 实现真正无工具；`agy` 仅传 `--sandbox`（空临时目录），`codex` 仅传 `-s read-only`（只读沙箱），二者均未显式禁用内置工具。
  2. （补充边界）输入并非无上限的全部未见池，脚本会先剔除 bare prerelease、把纯 `skills.sh Trending` 限额为 5 条、同仓库 `gh-rel:` 限额为 2 条，再按来源分层轮询截断至 `-MaxItems`（默认 400 条）。

### D10：`discover.ps1` 中 V2EX 正文摘要与 Reddit `selftext` 摘要并非 Wide 开关专属
- **文档位置**：`SOURCES.md` L32
  > “`-V2EXWide`（补 `latest` 与 `programmer` **及正文摘要**）、`-RedditWide`（**补 `selftext` 摘要**、默认扩到 `AI_Agents` 与 `GoogleGeminiAI`，按天缩放保留高赞 + 长文/外链混合帖）”
- **代码位置**：`tools/discover.ps1` L319–L320、L477、L504–L505
- **具体差异**：
  - `V2EX` 无论是否传 `-V2EXWide`，只要接口对象含 `content` 字段，都会调用 `Clean-Snippet` 提取最多 300 字符的 `Snippet`。
  - `Reddit` 无论是否传 `-RedditWide`，请求参数都固定包含 `fields=...,selftext,...` 并提取最多 380 字符的 `Snippet`。
  - `-V2EXWide` 实际仅控制是否额外拉取 `latest.json` 与 `node_name=programmer`（以及进入宽源上限）；`-RedditWide` 实际控制默认扩展版块列表、页数预算（`min(20, 4*winDays)`）及混合筛选配额。

### D11：`discover.ps1` 中基础 HN 源实为 Show HN；YouTube 窗口限制与过滤细节漂移
- **文档位置**：`SOURCES.md` L24、L26
  > L24：“HN 取窗口内的最新投稿；传 `-Interest` 时 HN 最多看窗口内 1000 条再按标题挑”
  > L26：“11 月 27 日起加 `-YouTube` 开关（需 yt-dlp）：每个兴趣词用 YouTube‘今天/本周’筛选搜索，再取精确上传时间按窗口截取……YouTube 用独立的 `-YouTubeQuery`（默认 claude code、codex cli、AI agent skills、MCP server）”
- **代码位置**：`tools/discover.ps1` L6、L264、L279–L286、L598–L600、L632–L640
- **具体差异**：
  1. 默认三源中的 HN 实际是 **Show HN**（`tags=show_hn`），并非全部 HN 投稿。
  2. YouTube 实际强限制 `$age = (UtcNow - $start).TotalDays <= 7`，窗口起点早于 7 天会直接抛出异常；且“今天”筛选（`EgIIAg%3D%3D`）的切换阈值在代码中是 `$age -le 1`（脚本顶部注释 L6 自身也存在漂移，写的是 `<= 2 days`）。
  3. 即使使用独立的 `-YouTubeQuery`，只要同时传了 `-Interest`（如 `SOURCES.md` L34 的日常建议命令），YouTube 结果在收尾阶段仍会被 `-Interest` 的 2/3 标题前缀匹配规则二次过滤。

---

## 三、平台兼容性漂移（横跨 `METHOD.md` 与 `SOURCES.md`）

### D12：`read-video.ps1` 与 `read-douyin.ps1` 仍硬编码 Windows 路径，文档未注明平台限制
- **文档位置**：`METHOD.md` L10（`./tools/read-video.ps1 -Url 链接`）；`SOURCES.md` L10（`read-douyin`）、L16（`read-video`）
- **代码位置**：`tools/read-video.ps1` L26–L31、L113；`tools/read-douyin.ps1` L27–L34
- **具体差异**：
  - `tools/read-video.ps1`：L26–L31 使用 `$env:LOCALAPPDATA\Microsoft\WinGet\Packages` 与 `*.exe` 做工具回退探测；L113 本地 whisper 转写硬编码 `$py = Join-Path $venv '.venv/Scripts/python.exe'`（Windows venv 路径）。在 macOS 上 `uv sync` 创建的是 `.venv/bin/python`，无字幕进入本地转写分支时会直接失败。
  - `tools/read-douyin.ps1`：L27–L34 自动探测浏览器仅列出 Windows 的 `ProgramFiles` / `LOCALAPPDATA` 下的 `chrome.exe` 与 `msedge.exe`。在 macOS 上若未显式传入 `-Browser <path>`，脚本会直接报错 `No Chrome or Edge found; pass -Browser <path>`。
