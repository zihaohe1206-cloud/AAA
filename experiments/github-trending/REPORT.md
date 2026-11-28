# GitHub Trending 采样

- `tools/discover.ps1` 新增 `-GitHubTrending`，默认采样日榜、周榜和月榜，可用 `-GitHubTrendingSince` 选期。用 UTF-8 读取榜单 HTML，提取仓库名、描述和本期新增星数。同一仓库保留新增星数最多的条目，再按新增星数降序应用现有 `-Limit` 和 `-Interest` 配额。抓取时间约束在 `[Since, Until)` 内，结果写入 `discover-github-trending.json`。单页失败会告警，其他成功页和来源照常处理。
- `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/test-discover.ps1` 退出码为 0，14 项通过。新增固定 HTML 测试涵盖三期去重、星数排序、UTF-8 与 HTML 实体解码、缺省描述、亚秒窗口、单页失败后继续采样和条数限制。两份脚本通过 ASCII 检查。`accept.ps1` 保持原样。
- 榜单是实时快照，历史需要每日保存分片。补跑旧窗口时，分片记录的是当前获取的快照，对条目时间作窗口约束。解析依赖 GitHub 当前的 HTML 结构与英文星数标签。沙箱里的 Windows PowerShell 直连 GitHub 时收到「基础连接已经关闭: 接收时发生错误。」本轮验证覆盖了离线测试，PowerShell 7 和双版本联网验收留待主导环境运行。`Nutlope/hallmark` 的上榜状态会随月榜变化。

## 可疑指令

GitHub 网页界面中的操作提示原样摘录，未执行。

> Reload to refresh your session.

> Dismiss alert
