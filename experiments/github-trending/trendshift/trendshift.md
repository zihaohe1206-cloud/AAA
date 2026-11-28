# Trendshift 历史排名调查报告

调查日期：2026-11-29（数据采集自 Trendshift 公开页面与 `robots.txt` / `/tos`）。未在网页中发现针对 agent 的可疑指令。

## 1. 5 个仓库的 Trendshift 页面与历史排名

5 个仓库全部在 Trendshift 上有独立页面，且 **5 个在 2026 年 11 月都曾登上 Trendshift 日榜总榜（Top 25 overall）**，并在 11 月 13 日当天同时出现在 Trendshift 日榜（总榜或对应语言榜）中。

### 1.1 `apex-compute/ANR`
- **URL**：https://trendshift.io/repositories/351552
- **首次上榜日期**：2026-11-12（Trendshift 日榜总榜 #14）
- **Trendshift 日榜历史（共 5 条，全在 11 月）**：
  - 2026-11-12：总榜 #14
  - 2026-11-13：总榜 #14
  - 2026-11-17：C++ #19
  - 2026-11-21：C++ #22
  - 2026-11-22：C++ #20
- **GitHub Trending 记录（Trendshift 侧）**：0 条

### 1.2 `openfilm/openfilm`
- **URL**：https://trendshift.io/repositories/297951
- **首次上榜日期**：2026-10-17（Trendshift TypeScript 榜 #10）
- **Trendshift 日榜历史（共 12 条）**：
  - 2026-10（6 条，均为 TypeScript 榜）：10-17 #10、10-19 #12、10-20 #17、10-21 #25、10-22 #23、10-24 #24
  - 2026-11（6 条）：
    - 2026-11-13：总榜 #11、TypeScript #5
    - 2026-11-14：总榜 #15、TypeScript #7
    - 2026-11-15：TypeScript #18
    - 2026-11-16：TypeScript #20
- **GitHub Trending 记录（Trendshift 侧）**：0 条

### 1.3 `debpalash/VoiceStudio`
- **URL**：https://trendshift.io/repositories/28176
- **首次上榜日期**：2026-05-14（Trendshift 总榜 #14、Python #6）
- **Trendshift 日榜历史（共 96 条，总榜最高 #1，如 2026-09-03、2026-09-13）**：
  - 2026-11（21 条）：
    - 总榜：2026-11-20 #24
    - Python 榜：11-01 #25、11-02 #21、11-03 #25、11-04 #21、11-06 #18、11-07 #14、11-08 #11、11-09 #10、11-10 #15、11-11 #17、11-12 #12、11-13 #12、11-15 #19、11-17 #16、11-18 #13、11-19 #11、11-20 #7、11-23 #23、11-24 #24、11-25 #13
- **GitHub Trending 记录（Trendshift 侧，共 49 条）**：8–10 月多次进总榜与 Python 榜；2026-11 仅 11-09（Python #8）与 11-10（Python #6），未进 GitHub 官方总榜。

### 1.4 `thtbee/nectarlink`
- **URL**：https://trendshift.io/repositories/312285
- **首次上榜日期**：2026-10-28（Trendshift Rust 榜 #24）
- **Trendshift 日榜历史（共 16 条）**：
  - 2026-10（2 条）：10-28 Rust #24、10-29 Rust #11
  - 2026-11（14 条）：
    - 总榜：2026-11-02 #12、2026-11-23 #13
    - Rust 榜：11-01 #21、11-02 #3、11-03 #5、11-04 #19、11-08 #10、11-13 #16、11-14 #25、11-18 #12、11-22 #11、11-23 #4、11-24 #11、11-25 #14
- **GitHub Trending 记录（Trendshift 侧）**：0 条

### 1.5 `morluto/rea`
- **URL**：https://trendshift.io/repositories/82054
- **首次上榜日期**：2026-10-04（Trendshift 总榜 #2、TypeScript #2）
- **Trendshift 日榜历史（共 83 条，2026-10-09 至 10-17 连续 9 天总榜 #1）**：
  - 2026-11（28 条）：
    - 总榜：2026-11-03 #23、2026-11-04 #19、2026-11-06 #21、2026-11-07 #24
    - TypeScript 榜：11-01 #8、11-02 #7、11-03 #5、11-04 #5、11-05 #7、11-06 #6、11-07 #4、11-08 #7、11-09 #8、11-10 #7、11-11 #13、11-12 #13、11-13 #13、11-14 #12、11-15 #14、11-16 #16、11-17 #9、11-18 #9、11-19 #15、11-20 #11、11-21 #16、11-23 #13、11-24 #17、11-25 #16
- **GitHub Trending 记录（Trendshift 侧，共 22 条）**：10-06 至 10-16 连续上榜；2026-11 仅 11-07（TypeScript #14），未进 GitHub 官方总榜。

## 2. Trendshift 榜单机制、结构与抓取规则

- **排序机制**：Trendshift 独立于 GitHub 官方 Trending，拉取 GitHub 公开数据后按专有动量评分（`score`）排序，综合评估短期内的 stars、forks、merged PRs 等活跃度突增，而非总星数。
- **榜单数量与条数**：
  - 仓库榜按时间窗口分为日榜（`/`）、周榜（`/weekly`）、月榜（`/monthly`）、年榜（`/yearly`），支持按编程语言细分；另设开发者榜（`/trending/developers`）、GitHub Trending 历史（`/github-trending-repositories`）、Live mentions（`/live-mentions`）和 Topics（`/topics`）。
  - 每个 Trendshift 榜单固定展示 **Top 25**（首页 HTML 内嵌恰好 25 条带 `score` 的排名记录）。
- **按日期查历史榜单的页面**：**未找到**公开的按日期回放全榜的静态 URL。实测 `https://trendshift.io/?date=2026-11-15` 返回与当日首页完全一致的列表，`https://trendshift.io/daily/2026-11-15` 返回 404，`sitemap.xml` 中也没有按日期归档的榜单路径。公开网页只能通过单个仓库页（`https://trendshift.io/repositories/<id>`）反查其历史上榜日期与名次；批量历史数据需订阅付费的 Trendshift Signal API。
- **`robots.txt`（出处：`https://trendshift.io/robots.txt`）**：
  - 允许根路径抓取，仅禁止 `/api/` 等敏感路径：“`User-Agent: *` / `Allow: /` / `Disallow: /api/`”（同时禁止 `/apikeys/`、`/admin/`、`/login`、`/signup`）。
- **服务条款（出处：`https://trendshift.io/tos`）**：
  - 未直接点名禁止网页爬虫，但禁止干扰服务与未授权访问，并明令禁止再分发原始 API 数据：“Interfere with the operation of Trendshift or attempt to gain unauthorized access to our systems”；“You may not re-distribute, resell, or publish the raw API data, or a substantial reproduction of it, to other people or companies without our written permission.”

## 3. 其他公开涨星榜线索

- **HelloGitHub（`hellogithub.com`）**：收录了 `debpalash/VoiceStudio` 与 `thtbee/nectarlink`。
- **Star History（`star-history.com`）**：收录并追踪了 `debpalash/VoiceStudio`。
- **OpenSourceAlternatives（`opensourcealternatives.to`）**：收录了 `openfilm/openfilm` 与 `debpalash/VoiceStudio`。
- **来源推断**：5 个仓库在 11 月均未上 GitHub 官方总榜（仅 VoiceStudio 与 rea 曾短暂上过 GitHub 语言榜），却在 **2026-11-13** 同一天全部出现在 Trendshift 日榜（ANR 总榜 #14、openfilm 总榜 #11 / TS #5、VoiceStudio Python #12、nectarlink Rust #16、rea TS #13），因此该抖音作者的「GitHub 飙升榜」高度可能直接或间接取材自 Trendshift。

## 4. 结论

Trendshift **可以**作为每日补充来源，且在这 5 个仓库中**能补上全部 5 个（5/5）**：仅抓取每日总榜 Top 25（`https://trendshift.io/`），5 个仓库在 2026 年 11 月都曾进入总榜（ANR 11-12/13、openfilm 11-13/14、VoiceStudio 11-20、nectarlink 11-02/23、rea 11-03/04/06/07）；且 `robots.txt` 允许访问首页，HTML 内直接嵌入了当日 Top 25 数据。唯一限制是公开网页不支持按日期回溯历史全榜，需每日定时抓取留存，且仅限自用分析、不可对外再分发原始榜单数据。
