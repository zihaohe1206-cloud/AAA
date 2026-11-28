# skills.sh 榜单作为每日采样来源调研

调研日期：2026-11-29（访问 `https://skills.sh/` 会 308 永久重定向到 `https://www.skills.sh/`）。

## 1. 站内可见榜单页

主榜单页顶部有三个 Tab，另有独立导航页 `/official`（按官方组织/厂商汇总，不是按安装量排行的技能榜）：

| 榜单 | URL | 排序依据 | 时间段 | 每页条数（SSR 实测） |
| :--- | :--- | :--- | :--- | :--- |
| All Time | `https://www.skills.sh/` | 累计总安装量（`installs`）降序 | 全部时间（另附最近 8 周每周安装量数组 `weeklyInstalls`） | RSC `initialSkills` 含 **600 条**；渲染出的独立 `<a>` 行 183 条（同仓库多技能折叠/合并展示） |
| Trending (24h) | `https://www.skills.sh/trending` | 近期安装量（`installs`）降序；Tab 标注 `Trending (24h)`，但 `<title>` 写的是 `Trending AI Agent Skills — This Week`，`/docs/api` 描述为 `recent growth` | 24 小时（页面 Tab 标注） | RSC `initialSkills` 含 **600 条**；渲染出的独立 `<a>` 行 169 条 |
| Hot | `https://www.skills.sh/hot` | 增量 `change`（最近 1 小时安装量减昨日同时段安装量）降序 | 1 小时对比昨日同时段（`1H / Change`） | RSC `initialSkills` 含 **600 条**；渲染出的独立 `<a>` 行 188 条 |
| Official（参考） | `https://www.skills.sh/official` | 官方认证组织列表（`Creator / Repos / Skills`） | 无 | 非技能排行，不作为趋势采样源 |

站内还提供按主题（`/topic/<slug>`）和按 Agent（`/agent/<slug>`）的分类入口，但主榜单本身没有额外的自定义时间段选择器（无 7d / 30d 等切换）。

## 2. 免登录 HTTP GET 获取方式：SSR HTML vs 公开 JSON API

### 2.1 页面 HTML（免登录可用）

三个榜单页（`/`、`/trending`、`/hot`）均为 Next.js App Router 服务端渲染（SSR），免登录、普通 `HTTP GET` 直接返回完整 HTML（200 OK）：

- **方式 A：解析内嵌 RSC JSON（推荐，信息最全且为精确整数）**  
  HTML 中的 `self.__next_f.push(...)` 脚本块内直接包含 `"initialSkills":[{...}]` JSON 数组，每个榜单固定包含 **600 条**，且数值为精确整数（非 `29.1K`、`4.6M` 缩写）：
  - `/` 字段：`source`, `skillId`, `name`, `installs`, `weeklyInstalls`（8 个整数的数组）, `isOfficial`
  - `/trending` 字段：`source`, `skillId`, `name`, `installs`
  - `/hot` 字段：`source`, `skillId`, `name`, `installs`, `installsYesterday`, `change`

- **方式 B：解析渲染后的 DOM 链接结构（备选）**  
  每条可见技能为 `<a class="group grid ..." href="/<owner>/<repo>/<skillId>">`（3 段路径，部分站点来源为 `/site/<domain>/<skillId>`）：
  - 排名：`<span class="... font-mono">1</span>`
  - 技能名：`<h3 ...>ai-video-generation</h3>`
  - 仓库：`<p class="... font-mono ...">beltsh/superpowers</p>`
  - 安装量：末尾 `<span class="font-mono text-sm text-foreground">29.1K</span>`（`/hot` 额外跟一个 `<span class="... text-green-500">+22</span>`；`/` 在 `<svg aria-label="Weekly installs: ...">` 中给出 8 周每周安装量）
  - 注意：DOM 中会对同一仓库的多个技能做折叠，导致渲染出的 `<a>` 只有 ~170–190 条且排名跳号（例如 `/trending` 渲染行排名为 `1, 5, 6, 7, 8...`），不如 `initialSkills` 完整。

### 2.2 官方 JSON API（需要鉴权，免登录不可用）

`https://www.skills.sh/docs/api` 文档列出了以下 REST 接口（Base URL: `https://skills.sh`）：
- `GET /api/v1/skills`（参数：`view=all-time|trending|hot`，`page`，`per_page` 1–500，`source`）
- `GET /api/v1/skills/search`
- `GET /api/v1/skills/curated`
- `GET /api/v1/skills/{source}/{skill}`
- `GET /api/v1/skills/audit/{source}/{skill}`

**实测结果**：不带凭证直接请求 `GET https://www.skills.sh/api/v1/skills?view=trending&per_page=5` 返回 **401 Unauthorized**：
> `{"error":"authentication_required","message":"This endpoint requires authentication. Pass a Vercel OIDC token (Authorization: Bearer <VERCEL_OIDC_TOKEN>) — see https://skills.sh/docs/api#authentication."}`

因此 `/api/v1/*` 不能免登录调用（需要部署在 Vercel 上或绑定 Vercel CLI 获取 OIDC Token）。

## 3. `robots.txt` 与使用条款中关于自动抓取的说明

- **`https://www.skills.sh/robots.txt`**：
  ```text
  User-Agent: *
  Allow: /
  Disallow: /internal/
  Disallow: /debug-security/
  Disallow: /search
  Disallow: /api/
  ```
  其中允许抓取 `/`（含 `/trending`、`/hot`），明确禁止抓取 `/api/` 与 `/search`。

- **`https://www.skills.sh/terms`（Public API 一节）**：
  > "Use of the public API is rate-limited per IP. Programmatic abuse, scraping that bypasses the rate limit, or use that materially degrades service for others may result in IP-level blocks. Reasonable use, including caching results on your own infrastructure, is encouraged and not restricted."

结论：低频（每日一次）抓取 `robots.txt` 允许的榜单页面并在本地缓存，不违背站点声明；不应高频请求或绕过限流。

## 4. 结论与接入建议

- **推荐每日来源 URL**：
  - 主源：`https://www.skills.sh/trending`（24 小时趋势榜，最贴合“每日采样近期上升技能”）。
  - 辅助源（可选）：`https://www.skills.sh/hot`（1 小时实时飙升榜，但绝对量级很小，例如榜首仅 30 次安装 / `+22`，噪声较大，适合作为补充信号而非唯一来源）。
- **推荐解析方式**：
  - 普通 `HTTP GET` 拉取页面 HTML（每日 1 次），用正则从 RSC 脚本块中提取 `\"initialSkills\":(\[\{.*?\}\])`，反转义 `\"` 后直接 `JSON` 解析，取前 N 条（例如按 `source` 去重后的前 30–50 条）。
  - 若未来 Next.js RSC 结构变动，可回退到解析 `<a href="/<owner>/<repo>/<skill>">` DOM 行。
- **每条可得字段**：
  - 名称：`name` / `skillId`
  - 仓库：`source`（如 `beltsh/superpowers`，对应详情页 `https://www.skills.sh/<source>/<skillId>`）
  - 安装量：`installs`（精确整数；`/trending` 为近 24h 安装量，`/` 为累计总安装量，`/hot` 为近 1h 安装量）
  - 变化量：`/trending` **无**变化量字段；`/hot` 有 `installsYesterday` 与 `change`；`/` 有 `weeklyInstalls`（近 8 周每周安装量数组，可自行算周环比）
  - 时间：**均无**技能首次发布时间或更新时间字段（仅隐含榜单本身的 24h / 1h 窗口，以及采样当日日期）。
- **主要局限**：
  1. **刷榜/同仓库霸榜风险**：`/trending` 榜首同一仓库（如 `beltsh/superpowers`）连续占满前 4 位且安装量几乎一致（29,041–29,054），采样入库前必须按 `source`（仓库）去重或限额。
  2. **缺少描述与发布时间**：榜单列表不含技能简介、GitHub Star 或创建日期，筛出候选后仍需访问详情页或对应 GitHub 仓库核实内容与原创性。
  3. **依赖前端 RSC 结构**：免登录无法使用 `/api/v1/skills`，解析 `initialSkills` 依赖 Next.js 序列化格式，需在脚本里做好解析失败告警。
