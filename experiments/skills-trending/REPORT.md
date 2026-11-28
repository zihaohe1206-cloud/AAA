# `-SkillsTrending` 实现报告

## 改动内容

1. **`tools/discover.ps1`**（保持纯 ASCII，兼容 Windows PowerShell 5.1 与 PowerShell 7）：
   - 文件头注释补充 `-SkillsTrending` 说明及 2026-11-29 覆盖 10/10 热门技能的依据。
   - 新增开关参数 `[switch] $SkillsTrending`，开启后将 `skills.sh Trending` 加入采集来源（分片文件自动命名为 `discover-skills-sh-trending.json`）。
   - 新增独立解析函数 `ConvertFrom-SkillsTrendingHtml`：从 Next.js 服务端渲染的 HTML 中定位转义后的 `\"initialSkills\":[...]` 数组，按括号深度与转义引号边界截取，包装为 JSON 对象 `{"v":"..."}` 经 `ConvertFrom-Json` 反转义（避免 PowerShell 7 对单元素 JSON 数组自动解包导致 `[0]` 取到首字符 `[` 的问题），再解析为对象数组；未找到、未闭合或解析为空时抛错，由外层 `try/catch` 转为来源告警而不影响其他来源。
   - 采集逻辑使用 `Invoke-WebRequest -UseBasicParsing` 并按 UTF-8 读取 `RawContentStream`；按 `source` 去重（`[ordered]@{}` 保留页面原顺序），仅保留同一来源排名最靠前的技能并统计该来源在榜内的其余技能数。
   - 字段映射：`Title` 为 `skillId (source) [N installs 24h]`（同来源有其余技能时追加 `, +k more`），`Url` 为 `https://www.skills.sh/<source>/<skillId>`，`Project` 在 `source` 符合 `owner/repo` 时填 `https://github.com/owner/repo`、否则留空；`TimeUtc` 取抓取时刻并约束进 `[Since, Until)`（并在 `New-Lead` 中保留亚秒精度以兼容窄窗口）。来源内保持页面原顺序，不再按时间重排。

2. **`tools/test-discover.ps1`**（保持纯 ASCII）：
   - 在 `Get-FixtureReply` 中为 `www.skills.sh/trending` 注入测试用假 HTML。
   - 新增测试 `skills.sh Trending parses initialSkills, deduplicates by source, keeps order, and stays in the window`：覆盖转义 JSON 解析、按 `source` 去重与 `+k more` 计数、页面原顺序、`Project` 两种情况（`owner/repo` 与域名）、时间窗口约束以及缺失 `initialSkills` 时的告警行为。
   - 末尾失败计数更新为 `of 16 checks failed`。

3. 未修改 `experiments/skills-trending/accept.ps1`。

## 测试结果

- 在沙箱内运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/test-discover.ps1`：16/16 项全部 `PASS`（含纯 ASCII 检查与新增 `skills.sh` 测试）。
- 沙箱内无法启动 `pwsh.exe`（系统拒绝访问）且无外网访问，PowerShell 7 与联网冒烟待主导在正常环境运行 `pwsh -NoProfile -File experiments/skills-trending/accept.ps1` 验收。

## 局限

- 依赖 `https://www.skills.sh/trending` 的 Next.js RSC 内嵌结构（`\"initialSkills\":[...]`）；若上游改版字段名或改为纯客户端加载，解析会抛错并触发来源告警。
- `TimeUtc` 为抓取时刻而非技能实际发布时间，仅表示当日趋势快照；跨日比较需每日采样累积。
- `Project` 仅按 `^[a-z0-9-]+/[a-z0-9_.-]+$` 识别 GitHub 仓库，非 GitHub 托管或带子路径的来源留空。
