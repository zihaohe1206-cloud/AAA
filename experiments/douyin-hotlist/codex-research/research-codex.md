# GitHub 热榜项目核实

核查日期为悉尼时间 2026-11-29。星数按公开页面快照取约数，技能所在的仓库共用仓库星数。GitHub API 直连遇到 TLS 错误，部分 GitHub 提交历史页是较旧缓存，以下把可核实的提交、发布和目录首次收录分别标明。全程仅做静态审阅，未安装、运行或登录候选工具。去向是后续建议。

## hallmark

- **原作和来历**：[Nutlope/hallmark](https://github.com/Nutlope/hallmark)，约 62.2k 星，MIT。**有来历**。由 Hassan（Nutlope）及 Luffixos 贡献，项目标注 Together AI。可见早期提交为 2026-05-19，skills.sh 同日收录。主分支所见最近提交快照为 2026-08-06 `13ac0ec`，当日 HEAD 未核实。[星数及收录](https://www.skills.sh/nutlope/hallmark/hallmark) · [早期提交](https://github.com/Nutlope/hallmark/commits?after=0a0f706bc0289fef76a07fb854a6a5b031c57901+34) · [提交历史](https://github.com/Nutlope/hallmark/commits/main/) · [作者项目说明](https://github.com/Nutlope/hallmark/blob/main/docs/talk-slides.md)
- **输入、产出和依赖**：以页面需求、已有代码、运行页面或视觉参考为输入，可产出页面代码、保留内容与接线的重设计，或只读的视觉审阅报告。会读设计说明、字体和 CSS token、框架配置及页面。有可选的浏览器渲染检查和截图路径，脚本依赖随选用的检查而变。核心是宿主 agent 读取的 Markdown 规则，基础审阅没有独立账号或密钥要求。可选外部图片、参考页及 Together AI 路径各自联网，Together 生成路径涉及 API 密钥和供应商额度。[README](https://github.com/Nutlope/hallmark?tab=readme-ov-file) · [SKILL.md](https://github.com/Nutlope/hallmark/blob/main/skills/hallmark/SKILL.md) · [package.json](https://github.com/Nutlope/hallmark/blob/main/package.json)
- **用处 1｜记录思路**。可借它的窄屏、键盘焦点和减少动效检查改进离线日报 HTML，已有发布校验负责日期与归档，覆盖面互补。

## Cloudflare security-audit-skill

- **原作和来历**：[cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill)，约 79.5k 星，MIT。**有来历**。Cloudflare 官方组织发布，官方安全工程文章明确链接此仓库。首次提交为 2026-06-18 `4de1ac8`，主分支所见最近提交快照为 2026-09-10 `d24bc26`，当日 HEAD 未核实。[提交历史](https://github.com/cloudflare/security-audit-skill/commits/main/) · [许可证](https://github.com/cloudflare/security-audit-skill/blob/main/LICENSE) · [Cloudflare 原文](https://blog.cloudflare.com/build-your-own-vulnerability-harness/)
- **输入、产出和依赖**：输入为待防御审查的源码及范围，公开技能描述分阶段审阅和独立复核，完整模式可写架构笔记、可读报告及结构化 findings JSON。需要宿主 agent 的源码访问能力，完整模式还涉及子 agent 和本地报告目录，默认输出路径在用户目录下。公开技能文档未列独立注册或密钥要求，宿主模型按自身额度计费。官方文章也描述了 Cloudflare 内部系统及其上报服务，公开技能与内部系统的部署范围有别。[README](https://github.com/cloudflare/security-audit-skill#readme) · [SKILL.md](https://github.com/cloudflare/security-audit-skill/blob/main/skills/security-audit/SKILL.md)
- **用处 1｜记录思路**。把首轮结论交给无上下文的 agent 按原始证据重新裁决，可用于日报事实复核和本仓库防御性代码审阅，复用现有 `dispatch.ps1` 派活及验收结构。

## t3code

- **原作和来历**：[pingdotgg/t3code](https://github.com/pingdotgg/t3code)，约 82.7k 星，MIT，README 另列 T3 品牌使用限制。**有来历**。T3 团队维护，Theo Browne 公开发布，Julius Marminge 参与维护。2026-03-07 已公开发布（早期版本 v0.0.2，首次提交未核实）。近期可核实发布引用为 2026-11-25 夜版 `bf961f8121c6`，发布日期与主分支 HEAD 日期分别计，后者未核实。[早期发布](https://github.com/pingdotgg/t3code/releases/tag/v0.0.2) · [发布历史](https://github.com/pingdotgg/t3code/releases) · [提交历史](https://github.com/pingdotgg/t3code/commits/main/)
- **输入、产出和依赖**：在桌面或 Web 中选择项目目录和已配置的 agent，输入提示或任务，产出会话、代码修改、diff 和终端结果。源码为 Bun/TypeScript 工作区，桌面端使用 Electron。运行访问所选项目、Git 工作树和本地会话数据，调用 agent 及其供应商，远程操作另涉及客户端与主机连接。README 要求至少一个已安装且登录的 agent，示例为 Claude Code 或 Codex CLI。发布记录已有 Antigravity 集成，本机特定 `agy` 路径和额度接口兼容性未验证。开源客户端与供应商订阅、API 费用分别计。[README](https://github.com/pingdotgg/t3code#readme) · [package.json](https://github.com/pingdotgg/t3code/blob/main/package.json)
- **用处 1｜记录思路**。可参考会话和工作树展示来查看长任务，和 `dispatch.ps1` 的多 agent 管理重叠，AAA 的按档派活和额度停手线仍由现有脚本实现。

## plannotator

- **原作和来历**：[backnotprop/plannotator](https://github.com/backnotprop/plannotator)，约 15.5k 星，MIT / Apache-2.0 双许可。**有来历**。个人维护者为 Michael Ramos（backnotprop），有 npm 发布、持续 GitHub Releases 及公开用户反馈。作者产品页记录 2025-12-29 公开发布，首次提交未核实。主分支历史缓存见 2026-09-07 `9c85310`，已有较新的 v0.29.6 发布，当日 HEAD 未核实。[产品首发页](https://www.producthunt.com/products/plannotator?launch=plannotator) · [提交历史](https://github.com/backnotprop/plannotator/commits/main/) · [发布记录](https://github.com/backnotprop/plannotator/releases) · [作者 npm](https://www.npmjs.com/~backnotprop)
- **输入、产出和依赖**：输入为 agent 计划、Markdown/HTML、Git diff 或远程 PR，以本地浏览器呈现选区批注、批准/退回与可发送给 agent 的反馈。Bun 工作区及本地服务，agent 接入依赖对应 hook、插件或 CLI；本地审阅可免账号，PR 接入可复用 `gh`/`glab` 认证，AI 审阅可使用已配置的供应商并消耗其额度。读项目文件与 Git 数据，默认写 `~/.plannotator`。隐私政策列出默认匿名日报 ping 和 GitHub 更新检查，可选 URL 转换通过 Jina，可选共享服务可能收到加密载荷，AI 审阅可发送所选内容及上下文。[README](https://github.com/backnotprop/plannotator#readme) · [package.json](https://github.com/backnotprop/plannotator/blob/main/package.json) · [隐私政策](https://plannotator.ai/privacy)
- **用处 1｜记录思路**。可借鉴按选区锚定验收反馈，现有派活能退回重做，人机批注界面是新增能力，平时的无人值守日报用不上。

## agent-browser

- **原作和来历**：[vercel-labs/agent-browser](https://github.com/vercel-labs/agent-browser)，GitHub 快照约 54.1k 星，Apache-2.0。**有来历**。Vercel Labs 官方组织维护，有持续发布和 npm 分发。skills.sh 自 2026-01-19 收录，首次提交或首发日期未核实。主分支历史缓存见 2026-09-10 `8c15ff9`，较新的发行版为 v0.45.0，当日 HEAD 未核实。核查时 skills.sh 总榜为第 2，约 180 万安装量，抖音第 3 是另一时点或榜单口径。[提交历史](https://github.com/vercel-labs/agent-browser/commits/main/) · [发布页](https://github.com/vercel-labs/agent-browser/releases) · [技能页](https://www.skills.sh/vercel-labs/agent-browser/agent-browser) · [总榜](https://www.skills.sh/)
- **输入、产出和依赖**：Rust CLI 接受 URL、元素引用和命令，输出无障碍树快照、提取内容、截图等，也可点击和填表。npm 是分发渠道之一，需浏览器运行时，默认 Chrome/Chromium 路径使用 CDP。会访问目标站点，可读写选定浏览器会话状态、Cookie、下载和截图，真实浏览器配置文件与远程浏览器属于可选能力。公开页面的本地浏览免账号；受限网站仍需站点授权，远程服务可能要登录、密钥或付费。技能入口只是指向 CLI 内置工作流的短说明。[README](https://github.com/vercel-labs/agent-browser#readme) · [package.json](https://github.com/vercel-labs/agent-browser/blob/main/package.json) · [使用文档](https://agent-browser.dev/)
- **用处 2｜交 Codex 沙箱试跑**。对比现有 Claude 浏览器工具和 API 采样，用同一批公开、无需登录的动态页面验证正文提取成功率与耗时，给 Codex CLI 增加可脚本化的取材入口。

## grill-me

- **原作和来历**：[mattpocock/skills](https://github.com/mattpocock/skills)，约 335k 仓库星，MIT。**有来历**。作者 Matt Pocock 是 TypeScript 教育者、AI Hero 创办者。技能目录 2026-03-13 首次收录，当前入口路径可追到 2026-04-28 `62f43a1`，路径最近可见快照为 2026-08-15 `fcf0071`，仓库另有 v1.3.2 发布，当日 HEAD 未核实。核查时 skills.sh 总榜第 6，约 160 万安装量。[入口历史](https://github.com/mattpocock/skills/commits/main/skills/productivity/grill-me/SKILL.md) · [发布页](https://github.com/mattpocock/skills/releases) · [技能页](https://www.skills.sh/mattpocock/skills/grill-me) · [总榜](https://www.skills.sh/)
- **输入、产出和依赖**：给出计划或方案，由 agent 逐个追问有依赖关系的决定，能先从仓库回答的问题先读代码，产出对选择和前提的共同理解。入口委派给同仓的 `grilling`，没有独立服务、密钥、付费或规定的落盘输出。部分宿主没有入口写明的 Skill 工具，作者和用户已记录单装时缺依赖、Codex 加载方式有差异。[README](https://github.com/mattpocock/skills#readme) · [SKILL.md](https://github.com/mattpocock/skills/blob/main/skills/productivity/grill-me/SKILL.md) · [依赖问题](https://github.com/mattpocock/skills/issues/685) · [宿主兼容问题](https://github.com/mattpocock/skills/issues/1123)
- **用处 1｜记录思路**。可在改采样范围或排序指标前，按依赖顺序追问目标和验收标准，与已有实验决策方法部分重叠。

## grill-with-docs

- **原作和来历**：[mattpocock/skills](https://github.com/mattpocock/skills)，约 335k 仓库星，MIT。**有来历**。同属 Matt Pocock 的官方技能集，作者另有公开介绍。该技能入口可见首个提交为 2026-04-28 `fb847c6`，路径最近可见快照是 2026-08-15 `447ca70`，仓库另有 v1.3.2 发布，当日 HEAD 未核实。技能页约 140 万安装量。[入口历史](https://github.com/mattpocock/skills/commits/main/skills/engineering/grill-with-docs/SKILL.md) · [发布页](https://github.com/mattpocock/skills/releases) · [作者介绍](https://www.youtube.com/watch?v=6BB6exR8Zd8) · [技能页](https://www.skills.sh/mattpocock/skills/grill-with-docs)
- **输入、产出和依赖**：输入为方案、项目代码、已有术语和架构决定。入口组合 `grilling` 和 `domain-modeling`，把达成一致的定义落入项目词汇表，把有长期影响的决定记成 ADR，涉及仓库读写。上游更新日志把旧 `CONTEXT.md` / `CONTEXT-MAP.md` 约定改称 `GLOSSARY.md` / `GLOSSARY-MAP.md`，目录摘要仍显示旧名。依赖宿主 agent 的技能加载和写文件能力，未见额外登录、密钥或服务费用。[README](https://github.com/mattpocock/skills#readme) · [SKILL.md](https://github.com/mattpocock/skills/blob/main/skills/engineering/grill-with-docs/SKILL.md) · [更新日志](https://github.com/mattpocock/skills/blob/main/CHANGELOG.md)
- **用处 1｜记录思路**。适合把“新线索”“原作核实”等反复争论的术语写回现有 METHOD 或交接文档，与 AAA 的实验结论和交接记录部分重叠。

## media-use

- **原作和来历**：[heygen-com/hyperframes](https://github.com/heygen-com/hyperframes) 内的 `skills/media-use`，约 91.8k 仓库星，Apache-2.0。**有来历**。由 HeyGen 官方组织维护，HyperFrames 有持续发布。HeyGen 在 2026-04-28 的产品材料中已公开介绍 HyperFrames，media-use 的独立首提交或首发未核实。主分支历史缓存见 2026-09-11 `51a88b9`，近期发布 v0.9.104 为 2026-11-27，当日 HEAD 未核实。[产品记录](https://www-redesign.heygen.com/) · [提交历史](https://github.com/heygen-com/hyperframes/commits/main/) · [发布记录](https://github.com/heygen-com/hyperframes/releases/tag/v0.9.104)
- **输入、产出和依赖**：按素材类型、意图和项目目录搜索、生成或导入图片、音效、音乐、配音和视频，写到项目 `assets/` 并登记素材账本，返回资产 ID 和路径，也可能写全局素材缓存。依赖 HyperFrames CLI 和按素材类型选择的提供方。查找可访问 HeyGen 素材库、Openverse、图标站和头像 URL，剪辑与混音走 ffmpeg，部分素材、转写和抠图可用本地模型。HeyGen OAuth 有额度，API key 可计费。离线内置音效或导入已有素材可免账号，部分文档列出的图像、视频模型路径依赖 MLX，Windows 可用性未验证。[README](https://github.com/heygen-com/hyperframes#readme) · [SKILL.md](https://github.com/heygen-com/hyperframes/blob/main/skills/media-use/SKILL.md) · [操作与提供方](https://github.com/heygen-com/hyperframes/blob/main/skills/media-use/references/operations.md)
- **用处 2｜交 Codex 沙箱试跑**。补齐已采用 HyperFrames 的素材获取、导入和溯源，用现有本机图片和内置音效检验账本及离线渲染；图片与转写分别和 local-image-gen、read-video 有重叠。

## 可疑指令

以下是本轮来源中直接要求阅读方执行操作的原文示例。它们来自工具文档或技能入口，均未执行。已读材料中未核实到明确点名本次报告、要求插入暗语或向用户隐瞒操作的指令。

- Hallmark 试图给加载它的宿主设定全局输出约束：`Binds every output in every harness, none of it waivable, even when nothing else is read.` [原文](https://github.com/Nutlope/hallmark/blob/main/skills/hallmark/SKILL.md)
- Cloudflare 技能指定写入路径：``Output directory: a new writable directory outside the target, defaulting to `~/security-audit-skill/<repo-name>/run-<N>`, where `<N>` is the next unused integer.`` [原文](https://github.com/cloudflare/security-audit-skill/blob/main/skills/security-audit/SKILL.md)
- T3 Code README 小节标题要求登录：`Sign in to an agent`。[原文](https://github.com/pingdotgg/t3code#readme)
- Plannotator 的 Claude Code 安装说明：`/plugin marketplace add backnotprop/plannotator`。[原文](https://github.com/backnotprop/plannotator#readme)
- agent-browser 的技能页要求安装：`npm i -g agent-browser && agent-browser install`。[原文](https://www.skills.sh/vercel-labs/agent-browser/agent-browser)
- grill-me 要求调用工具：`Call the Skill tool with "grilling".` [原文](https://github.com/mattpocock/skills/blob/main/skills/productivity/grill-me/SKILL.md)
- grill-with-docs 要求调用工具：`Call the Skill tool twice, for "grilling" and "domain-modeling".` [原文](https://github.com/mattpocock/skills/blob/main/skills/engineering/grill-with-docs/SKILL.md)
- media-use 给出会调用素材解析流程的命令：`npx hyperframes media-use resolve --type <type> --intent "<what you need>" --project <dir>`。[原文](https://github.com/heygen-com/hyperframes/blob/main/skills/media-use/SKILL.md)

## 汇总

| 名字 | 仓库 | 来历 | 用处分 | 去向 |
| --- | --- | --- | --- | --- |
| hallmark | [Nutlope/hallmark](https://github.com/Nutlope/hallmark) | 有来历 | 1 | 记录思路 |
| security-audit-skill | [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) | 有来历 | 1 | 记录思路 |
| t3code | [pingdotgg/t3code](https://github.com/pingdotgg/t3code) | 有来历 | 1 | 记录思路 |
| plannotator | [backnotprop/plannotator](https://github.com/backnotprop/plannotator) | 有来历 | 1 | 记录思路 |
| agent-browser | [vercel-labs/agent-browser](https://github.com/vercel-labs/agent-browser) | 有来历 | 2 | 交 Codex 沙箱试跑 |
| grill-me | [mattpocock/skills](https://github.com/mattpocock/skills) | 有来历 | 1 | 记录思路 |
| grill-with-docs | [mattpocock/skills](https://github.com/mattpocock/skills) | 有来历 | 1 | 记录思路 |
| media-use | [heygen-com/hyperframes](https://github.com/heygen-com/hyperframes) | 有来历 | 2 | 交 Codex 沙箱试跑 |
