# GitHub 热榜核实

2026-11-29（悉尼）。星数取 GitHub API 快照，提交日期用 UTC，提交指默认分支。所有去向均为建议，本轮只读。

## Magpie

- **原作与来历**　[ yetone/magpie](https://github.com/yetone/magpie)，42,750 星，MIT。维护者 yetone 是有既有开源作品的个人作者，原 OpenAI Translator 仓库也可从其旧地址追溯。**有来历**。仓库创建于 2026-09-23，未核实首提交或首发，已见持续发布及外部用户反馈。最新 `6f9f1509a3b9ccc6a11fd2d1b99c16274a0777dd`（2026-11-28）。[元数据](https://api.github.com/repos/yetone/magpie) · [提交](https://github.com/yetone/magpie/commit/6f9f1509a3b9ccc6a11fd2d1b99c16274a0777dd) · [发布](https://github.com/yetone/magpie/releases) · [作者旧作](https://github.com/yetone/openai-translator)
- **入口与数据**　Go 入口 `main.go` 注册内置插件并进入 CLI。输入是 agent 的模型请求、服务商配置、订阅登录或 API key。默认本地网关监听 `127.0.0.1:3425`，转换 OpenAI Chat/Responses、Anthropic Messages 和 Gemini 协议，把请求发往选定上游，输出流式响应及用量状态。配置和状态可写入 `~/.config/magpie`，也可改写 agent 配置。源码构建依赖 Go，桌面构建另需平台 WebView，发布版有 Windows CLI。工具本身开源，上游需相应订阅、密钥或本地模型，按量渠道和 ChatGPT credits 可能产生费用。[入口](https://github.com/yetone/magpie/blob/main/main.go) · [运行参考](https://github.com/yetone/magpie/blob/main/docs/reference.md)
- **额度与凭据**　按服务商读取用量与重置窗口，Claude 文档明确提到 `/usage`。路由参考适用于模型的最满窗口及重置时刻，收到额度类 429 后可让账号休眠，尚未输出时重试下一个候选。订阅发现会读取 Claude Code、Codex 登录文件和系统凭据存储，另支持自行登录及粘贴 API key。使用订阅意味着把对应会话凭据交给**本机 Magpie 进程**复用。文档未显示必须把密码交给 Magpie 厂商。agy 的专用切号模式可写入 Windows Credential Manager 并在 Magpie 目录备份旧登录，和仅查询额度有实质区别。关闭订阅发现后仍可用 API-key 服务商。[README](https://github.com/yetone/magpie#how-it-fits-together) · [额度与账号文档](https://github.com/yetone/magpie/blob/main/docs/reference.md)
- **1 分，记录思路。** 与 `quota.ps1` 重叠的是额度窗口和读数状态，`dispatch.ps1` 负责按任务选独立 CLI 和推理档，Magpie 在模型请求层转发和切换。可参考读数时间、分服务商刷新及失败原因字段，本轮建议保留 AAA 的凭据边界。

## Open Code Review

- **原作与来历**　[alibaba/open-code-review](https://github.com/alibaba/open-code-review)，57,037 星，Apache-2.0。阿里巴巴组织维护，**有来历**。仓库创建于 2026-05-18，首提交或首发未核实。最新 `d4f568f71d3a9d5c5ec972791b1509e40cd31ad1`（2026-11-25）。[元数据](https://api.github.com/repos/alibaba/open-code-review) · [提交](https://github.com/alibaba/open-code-review/commit/d4f568f71d3a9d5c5ec972791b1509e40cd31ad1) · [发布](https://github.com/alibaba/open-code-review/releases)
- **入口与数据**　Go CLI `ocr`，需要 Git ≥2.41，可经 npm 或发布二进制分发。输入是工作区、提交、分支范围或 PR 的 diff 和仓库上下文，产出定位到文件行的结构化问题及评审稿。委托技能先通过 `preview` 列出纳入和排除的文件，再通过 `rule` 为文件选规则，宿主读 diff、源码和 Git 历史，生成覆盖与发现报告。原生模式另配模型 endpoint，变更及所读上下文可发往该 endpoint。认证和费用随服务商而定。委托模式沿用宿主认证及额度。远程 PR 或发布评论涉及托管平台及其权限。[委托 SKILL.md](https://github.com/alibaba/open-code-review/blob/main/skills/open-code-review-delegate/SKILL.md) · [README](https://github.com/alibaba/open-code-review#how-to-use)
- **2 分，交 Codex 沙箱试跑。** 与 AAA 的单次通审重叠在 diff 审查。原生 OCR 先确定文件、按相关性分组、按文件分配规则，再用隔离上下文审组并做独立定位和复核。AAA 让两家各自看完整输入一次再取并集，依靠独立视角提高覆盖。OCR 作者基准报告精确率更高、召回率更低，无法直接推出双家并集的结果。适合将统一文件清单、排除理由、发现定位和覆盖记录作为增量，用同一份已标注的本地变更与现有做法比较。[架构与基准](https://github.com/alibaba/open-code-review#benchmark)

## CLI-Anything

- **原作与来历**　[HKUDS/CLI-Anything](https://github.com/HKUDS/CLI-Anything)，67,230 星，Apache-2.0。香港大学 Data Intelligence Lab（HKUDS）组织维护，**有来历**。仓库创建于 2026-03-08，首提交或首发未核实。默认分支最新 `34f519533bc175d2fe287ab8316b0dd99bb9cc43`（2026-09-22）。GitHub API 的仓库级 push 时间较晚，未用作默认分支日期。[元数据](https://api.github.com/repos/HKUDS/CLI-Anything) · [提交](https://github.com/HKUDS/CLI-Anything/commit/34f519533bc175d2fe287ab8316b0dd99bb9cc43) · [维护组织](https://github.com/HKUDS)
- **入口与数据**　生成器用 `cli-anything-plugin/HARNESS.md` 指导编码 agent 分析本机源码或远程仓库、映射 GUI 操作到真实后端并写出 Python/Click 子命令、REPL、JSON、状态持久化及测试。依赖 Python 3.10+、宿主 agent、目标源码或软件及适配器所调用的库或程序。Windows 的 Claude 路径还涉及 Git Bash 或 WSL。生成的适配器读写用户指定的项目、状态 JSON 和导出文件，按需启动真实后端。CLI-Hub 查询远程注册表并可下载安装适配器。本地适配器没有统一登录或付费要求，宿主模型与远程服务适配器各有自己的认证和费用。[HARNESS.md](https://github.com/HKUDS/CLI-Anything/blob/main/cli-anything-plugin/HARNESS.md) · [README](https://github.com/HKUDS/CLI-Anything)
- **1 分，记录思路。** 补的是把已知软件后端变成稳定可调用的 CLI，和 REA 取证、视频采样及现有本地 ComfyUI 流程只有部分交集。可借鉴探测命令、JSON 输出及调用真实后端的端到端测试。适配器仍受目标登录和接口限制，未见证据表明能解决抖音或 B 站读取缺口。

## Impeccable

- **原作与来历**　[pbakaus/impeccable](https://github.com/pbakaus/impeccable)，118,312 星，Apache-2.0。Paul Bakaus 个人维护，npm 有连续发布，官方展示了实际案例。**有来历**。最早核到 `9ee3afcdf977d004fc7f8df3e247c9beaeb18789`（2025-11-16，Initial commit），最新 `2fc5e1459efbbf06d92c7306517c286bf12490cf`（2026-11-26）。[元数据](https://api.github.com/repos/pbakaus/impeccable) · [首次提交](https://github.com/pbakaus/impeccable/commit/9ee3afcdf977d004fc7f8df3e247c9beaeb18789) · [最新提交](https://github.com/pbakaus/impeccable/commit/2fc5e1459efbbf06d92c7306517c286bf12490cf) · [npm](https://www.npmjs.com/package/impeccable) · [项目案例](https://impeccable.style)
- **入口与数据**　`package.json` 声明 Node ≥18.19 和 `cli/bin/cli.js`。技能读取产品目标、`PRODUCT.md`、`DESIGN.md` 和 UI 源码，可给出设计评审、修订代码，或把状态和截图写到 `.impeccable/`。规则扫描器读源码或 HTML，输出终端结果、JSON 或 SARIF。渲染 URL 时使用 Chrome/Edge 并访问目标页面。CLI 通过 npm 分发，检测引擎使用 Rust 二进制，纯技能可单独复制。离线规则扫描无需模型账号，技能调用使用宿主 agent。Live 模式可改源码和跑项目自定义校验脚本，README 还说明其 Apply 回退可用关闭审批和沙箱的方式启动 Codex 或 Claude。因此 AAA 的可比试验只适合离线扫描路径。[包入口](https://github.com/pbakaus/impeccable/blob/main/package.json) · [Live 与检测文档](https://github.com/pbakaus/impeccable#live-mode)
- **2 分，交 Codex 沙箱试跑。** Impeccable 与 [Nutlope/hallmark](https://github.com/Nutlope/hallmark) 都给 agent 设计规范和审查流程。Hallmark 以 build、audit、redesign、study 为入口，偏重页面设计、主题、方向与参考提炼。Impeccable 提供更细粒度的修改词汇，并有可脱离 agent 的确定性检测。AAA 的发布日期验收已经覆盖报告元数据，检测器可在同一期离线日报上补查界面反模式，衡量行动项和误报。Hyperframes 负责 HTML 转视频，职责不同。[Hallmark 原作](https://github.com/Nutlope/hallmark) · [Impeccable 命令](https://github.com/pbakaus/impeccable#how-it-works)

## 可疑指令

以下原样引用的是审阅时看到的第三方操作请求，未执行。普通安装示例也列在这里，因为它们要求执行命令或改变本机状态。

- Magpie README：`curl -fsSL https://usemagpie.ai/install.sh | sh`
- Open Code Review README：`npx skills add alibaba/open-code-review`
- Open Code Review 委托技能：“Choose a unique absolute path outside the repository and create its parent directory.”
- CLI-Anything README：`npx skills add HKUDS/CLI-Anything --skill cli-hub-meta-skill -g -y`
- Impeccable README：`npx impeccable install`，以及关于安装 hook 的 “Say yes.”

## 汇总

| 名字 | 仓库 | 来历 | 用处分 | 去向 |
|---|---|---|---:|---|
| Magpie | [yetone/magpie](https://github.com/yetone/magpie) | 有来历 | 1 | 记录思路 |
| Open Code Review | [alibaba/open-code-review](https://github.com/alibaba/open-code-review) | 有来历 | 2 | 交 Codex 沙箱试跑 |
| CLI-Anything | [HKUDS/CLI-Anything](https://github.com/HKUDS/CLI-Anything) | 有来历 | 1 | 记录思路 |
| Impeccable | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) | 有来历 | 2 | 交 Codex 沙箱试跑 |
