# Trendshift 日榜来源

## 数据位置

实际取得的 [Trendshift 首页](https://trendshift.io/) 返回 HTTP 200。服务端 HTML 的 `script[type="application/ld+json"]` 含一个指向首页的 Schema.org `ItemList`，共 25 条。每条 `ListItem` 的 `position` 是榜位，`url` 是仓库详情页，`item` 内的 `SoftwareSourceCode` 给出 `name`、`description`、`codeRepository` 和 `programmingLanguage`。页面另有 RSC `initialData`，包含 `rank`、`score` 和 `repository_id`。本实现选用可直接解码的 JSON-LD，标题采用榜位。

[历史调查](../github-trending/trendshift/trendshift.md) 记录的 5 个仓库在 11 月都进过总榜。该调查把 11 月 13 日的同时上榜记为总榜和语言榜合计，其中 2 个在总榜。

## 改动

`tools/discover.ps1 -Trendshift` 每次运行请求一次首页，从 `RawContentStream` 读取 UTF-8。独立解析函数按 `position` 输出，缺详情页链接时回退到 GitHub。抓取时刻沿用快照来源的窗口约束，配置 `-OutDir` 时写入 `discover-trendshift.json`。缺少榜单或没有可用仓库时，来源发出告警，其他来源继续运行。

## 验证

- PowerShell 7.6.9 与 Windows PowerShell 5.1 的离线测试均通过 18 项，覆盖榜位、字段、转义及 UTF-8、亚秒时间窗口和缺失或空榜单告警。两个脚本均通过 ASCII 检查。
- 原样运行 `accept.ps1`。两版离线测试均通过，联网冒烟均未生成分片。直接运行收集器定位到 PowerShell HTTPS 连接错误，7 报 `The SSL connection could not be established`，5.1 报「基础连接已经关闭: 接收时发生错误」。
- 用 Node.js 实际取得的首页 HTML 回放收集器的响应流，两版 PowerShell 均生成分片，各有 25 个 GitHub 项目链接，首尾榜位为 #1 和 #25。该回放验证了真实页面结构和分片写入。

## 局限

首页提供当前日榜快照。要积累历史全榜，每天运行一次并分日保存。默认 `-Limit 12` 适合取候选，保存整榜时使用 `-Limit 25` 或更高。页面结构变动后需要重新核对 JSON-LD。采集使用公开首页，分片供内部分析。

## 可疑指令

在检查的首页榜单数据中未发现针对 agent 的可疑指令。
