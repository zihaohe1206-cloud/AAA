# 两个外部技能仓库调研（skill-survey）

调研范围（仅静态阅读 `SKILL.md`，未运行任何脚本）：
- `mattpocock__skills`（提交 `bbadaa631c37`，39 个技能）
- `anthropics__skills`（提交 `e4bb5d960d87`，20 个技能，含 `template/SKILL.md`）

本项目 7 类高频任务映射编号：
1. 公开源采样与排序（PowerShell 脚本）
2. 原作核实（读网页、核日期与证据）
3. 写中文日报（离线单文件 HTML + 逐句核事实）
4. 派活与验收（codex/claude/agy CLI + 验收命令 + 升档）
5. 维护文档与交接（AGENTS.md / METHOD.md / NEXT.md）
6. 技能管理（发现、安装、冒烟、退役）
7. 实验设计（同输入对照、盲评）

## 技能总表（共 59 项）

| 仓库/路径 | 一句话用途 | 对应任务 | 与已有能力重复 | 分数 |
| --- | --- | --- | --- | --- |
| `mattpocock__skills/skills/engineering/ask-matt` | 本仓库技能路由器，按场景推荐该走哪条工作流 | - | 否（仅服务其自有体系） | 0 |
| `mattpocock__skills/skills/engineering/code-review` | 相对固定基点并行开双子 agent 分轴审查 Standards 与 Spec | 4, 1 | 否 | 2 |
| `mattpocock__skills/skills/engineering/codebase-design` | 定义深模块（module/interface/depth/seam/adapter）统一设计词汇 | 1 | 否 | 1 |
| `mattpocock__skills/skills/engineering/diagnosing-bugs` | 强制先造可复现的快速红绿反馈环，再最小化、提假设并修 bug | 1, 4 | 否 | 1 |
| `mattpocock__skills/skills/engineering/domain-modeling` | 维护 `GLOSSARY.md` 与 `docs/adr/`，消除领域术语歧义 | 5 | 否 | 1 |
| `mattpocock__skills/skills/engineering/grill-with-docs` | 通过访谈打磨方案并同步落盘词汇表与 ADR | 5 | 部分（与 `/grill-me` 类似） | 0 |
| `mattpocock__skills/skills/engineering/implement` | 按 ticket 执行 TDD 实现、代码审查并提交 | 4 | 否（强绑定其 tracker 流程） | 0 |
| `mattpocock__skills/skills/engineering/implement-spec` | 按任务依赖图并行派发子 agent 在独立 worktree 实现整份 spec | 4 | 部分（本项目已有 `dispatch.ps1`） | 1 |
| `mattpocock__skills/skills/engineering/improve-codebase-architecture` | 扫描代码库浅模块并生成 HTML 架构重构建议报告 | 1 | 否 | 0 |
| `mattpocock__skills/skills/engineering/pr` | 用最小图示、前后证据与可逆性评估写 PR 正文 | - | 否（本项目以本地提交为主） | 0 |
| `mattpocock__skills/skills/engineering/prototype` | 快速做一次性逻辑 HTML 或多变体 UI 原型验证设计问题 | 7 | 否 | 0 |
| `mattpocock__skills/skills/engineering/research` | 派后台子 agent 只查一手信源并输出带引用的 Markdown 笔记 | 2 | 是（与 Claude 内置 `deep-research` 及现有研究子 agent 重叠） | 1 |
| `mattpocock__skills/skills/engineering/retro` | 会话复盘，按导航/自动检查/规范/无用指令等维度改进 agent 环境 | 5, 4 | 否 | 2 |
| `mattpocock__skills/skills/engineering/setup-matt-pocock-skills` | 初始化该仓库工程技能所需的 issue tracker、标签与目录配置 | - | 否（仅服务其自有体系） | 0 |
| `mattpocock__skills/skills/engineering/tdd` | 在约定 seam 上按垂直切片做红绿测试驱动开发 | 1, 4 | 否 | 1 |
| `mattpocock__skills/skills/engineering/to-spec` | 将当前对话直接综合为结构化 spec 并发布到 issue tracker | - | 否 | 0 |
| `mattpocock__skills/skills/engineering/to-tickets` | 将 spec 拆分为带阻塞边的垂直切片 ticket | 4 | 否 | 0 |
| `mattpocock__skills/skills/engineering/triage` | 用状态机分类、复现并整理外部 issue/PR 为 agent brief | - | 否（本项目无外部 issue 队列） | 0 |
| `mattpocock__skills/skills/engineering/wayfinder` | 用决策地图与决策 ticket 推进超单会话的大型模糊规划 | - | 否 | 0 |
| `mattpocock__skills/skills/engineering/wizard` | 生成交互式 bash 向导引导人工完成配置/密钥等手动步骤 | - | 否 | 0 |
| `mattpocock__skills/skills/in-progress/chief-of-staff` | 委派子 agent 干活并用带日期/提交号的 wiki 持久化经验 | 4, 5 | 部分（与本项目主导派活 + `runs/`/`AGENTS.md` 机制重叠） | 1 |
| `mattpocock__skills/skills/in-progress/claude-handoff` | 写交接摘要到临时目录并直接启动后台 `claude --bg` 续跑 | 4, 5 | 部分（绑定 Claude CLI，与 `dispatch.ps1` 重叠） | 0 |
| `mattpocock__skills/skills/in-progress/loop-me` | 访谈用户识别重复流程并产出可自动化 workflow 规格 | - | 否 | 0 |
| `mattpocock__skills/skills/in-progress/setup-ts-deep-modules` | 为 TypeScript 仓库配置 `dependency-cruiser` 强制深模块边界 | - | 否（本项目主力为 PowerShell） | 0 |
| `mattpocock__skills/skills/in-progress/software-factory` | 定义无人值守软件工厂的统一术语与服务选型框架 | - | 否 | 0 |
| `mattpocock__skills/skills/in-progress/writing-beats` | 从素材堆逐节（beat）交互式推进文章写作并维护概念前置 | 3 | 否（强人工多轮交互，不适合无人日报） | 0 |
| `mattpocock__skills/skills/in-progress/writing-fragments` | 通过访谈挖掘零散写作素材片段，暂不定结构 | - | 否 | 0 |
| `mattpocock__skills/skills/in-progress/writing-shape` | 将素材堆逐段塑形为文章并讨论段落形式（散文/列表/表格） | 3 | 否（强人工多轮交互） | 0 |
| `mattpocock__skills/skills/misc/git-guardrails-claude-code` | 配置 Claude Code 的 PreToolUse hook 拦截危险 git 命令 | - | 否（本项目规则禁止改 agent 安全设置） | 0 |
| `mattpocock__skills/skills/misc/migrate-to-shoehorn` | 将 TypeScript 测试中的 `as` 断言迁移为 `@total-typescript/shoehorn` | - | 否 | 0 |
| `mattpocock__skills/skills/misc/scaffold-exercises` | 按 ai-hero-cli 规范脚手架生成课程练习目录 | - | 否 | 0 |
| `mattpocock__skills/skills/misc/setup-pre-commit` | 在 JS/TS 仓库配置 Husky + lint-staged + Prettier 预提交钩子 | - | 否 | 0 |
| `mattpocock__skills/skills/productivity/grill-me` | 无状态深度访谈，打磨方案或设计 | - | 是（与现有 `/grill-me` 重复） | 0 |
| `mattpocock__skills/skills/productivity/grilling` | 按决策树前沿分轮提问的底层访谈原语 | - | 是（与 `/grill-me` 重复） | 0 |
| `mattpocock__skills/skills/productivity/handoff` | 将当前会话压缩为可移植交接文档写入系统临时目录 | 5 | 部分（本项目交接落盘在仓库 `NEXT.md`/`runs/`） | 1 |
| `mattpocock__skills/skills/productivity/teach` | 跨多会话按学习区与 HTML 课程教用户新概念 | - | 否 | 0 |
| `mattpocock__skills/skills/productivity/to-questionnaire` | 将需要向他人获取的信息整理成结构化异步问卷 | - | 否 | 0 |
| `mattpocock__skills/skills/productivity/wait-what` | 上一条回复没听懂时，用简明英语与词汇表重新解释 | - | 否 | 0 |
| `mattpocock__skills/skills/productivity/writing-for-agents` | 面向 agent 撰写文档/技能的系统方法（指针、信息层级、完成标准、删无用指令） | 5, 6 | 否（与 `skill-creator` 互补，更偏指令工程与减负） | 2 |
| `anthropics__skills/skills/academy-guide` | 回答 Claude 产品用法问题后按目录推荐 Claude Academy 课程 | - | 否 | 0 |
| `anthropics__skills/skills/algorithmic-art` | 先写生成艺术哲学再用 p5.js 输出交互式单文件 HTML | - | 否 | 0 |
| `anthropics__skills/skills/brand-guidelines` | 将 Anthropic 官方品牌色与字体应用到各类产物 | - | 否 | 0 |
| `anthropics__skills/skills/canvas-design` | 基于视觉哲学生成静态海报/艺术类 PNG 或 PDF | - | 部分（本项目已有 `local-image-gen`） | 0 |
| `anthropics__skills/skills/claude-api` | Claude API / Anthropic SDK 的模型 ID、迁移、评估与调用参考 | - | 否（本项目通过 CLI 派活而非直接调 API） | 0 |
| `anthropics__skills/skills/discernment-nudge` | 在实质性回答末尾附 2-3 个具体追问，提示用户核查事实与假设 | 3 | 否（面向聊天交互，日报需直接核实而非留给用户追问） | 0 |
| `anthropics__skills/skills/doc-coauthoring` | 三阶段协作写文档（收集上下文、逐节打磨、无上下文子 agent 读者测试） | 5 | 否（仅阶段 3 读者测试适合本项目，前两阶段偏人工协作） | 1 |
| `anthropics__skills/skills/docx` | 创建、读取、编辑、批注和校验 `.docx` Word 文档 | - | 是（Claude 内置 `docx`） | 0 |
| `anthropics__skills/skills/frontend-design` | 反模板化的前端视觉设计指南（排版、配色、两阶段计划与自检） | 3 | 否 | 2 |
| `anthropics__skills/skills/internal-comms` | 按公司模板撰写 3P 更新、内部通讯、FAQ 与事故报告 | - | 否 | 0 |
| `anthropics__skills/skills/mcp-builder` | 构建并评估 Python/TypeScript MCP 服务器的完整指南 | - | 否 | 0 |
| `anthropics__skills/skills/pdf` | 读取、拆分、合并、OCR、填表与生成 PDF 文档 | - | 是（Claude 内置 `pdf`） | 0 |
| `anthropics__skills/skills/pptx` | 创建、编辑、主题化与视觉 QA `.pptx` 演示文稿 | - | 是（Claude 内置 `pptx`） | 0 |
| `anthropics__skills/skills/skill-creator` | 创建、迭代、基准测试、盲评与触发描述优化技能的完整工作流 | 6, 7 | 是（Claude 内置 `skill-creator`） | 1 |
| `anthropics__skills/skills/slack-gif-creator` | 用 PIL 生成并优化适配 Slack 规格的动图 GIF | - | 否 | 0 |
| `anthropics__skills/skills/theme-factory` | 为幻灯片或 HTML 产物套用 10 套预设或自定义色彩字体主题 | 3 | 否（偏简单换肤，收益弱于 `frontend-design`） | 1 |
| `anthropics__skills/skills/web-artifacts-builder` | 用 React + Tailwind + shadcn/ui 打包复杂单文件 HTML artifact | 3 | 否（日报为轻量离线中文 HTML，无需 React 打包链） | 0 |
| `anthropics__skills/skills/webapp-testing` | 用 Python Playwright 与服务生命周期脚本测试本地 Web 应用 | - | 部分（已有 `built-in-browser`） | 0 |
| `anthropics__skills/skills/xlsx` | 用 openpyxl/pandas 创建、编辑、公式重算与校验电子表格 | - | 是（Claude 内置 `xlsx`） | 0 |
| `anthropics__skills/template` | 空白技能模板占位文件 | - | 否 | 0 |

## 2 分技能的最小试验（按预期收益排序，共 4 项）

### 1. `writing-for-agents`（`mattpocock__skills/skills/productivity/writing-for-agents`）
- **真实输入**：本项目根目录的 `AGENTS.md`（或 `.agents/skills/local-image-gen/SKILL.md`）以及最近 2 次会话中 agent 漏读/误读规则的记录（取自 `runs/`）。
- **旧方法**：人工或 agent 凭直觉往 `AGENTS.md` 追加条款，导致常驻上下文越来越长、同类规则散落、出现“不要……”式否定句与无用指令。
- **怎么比**：在同一份 `AGENTS.md` 副本上，对照组按旧习惯做一次常规精简；实验组严格按 `writing-for-agents` 的原则（信息层级下沉、上下文指针前置触发词、逐句剔除 no-op、否定改肯定、补清晰完成标准）改写。再把两版文档分别交给无聊天历史的 fresh 子 agent 执行同一项真实交接任务（如“按规定检查工作区并准备当日采样命令”）。
- **验收标准**：(1) 改写版 token/行数显著减少（目标 ≥15%）且 `tools/check-docs.ps1` 全绿、不丢失任何安全边界与硬约束；(2) 无历史子 agent 对关键规则的遵循率（如 ASCII 约束、不跳过 `start.ps1`、正确引用 `NEXT.md`）不低于甚至高于原版。

### 2. `retro`（`mattpocock__skills/skills/engineering/retro`）
- **真实输入**：最近一次出现过反复返工或命令失败的真实运行记录（`runs/` 中最近一份完整日志，或一次派活失败重跑的 transcript）。
- **旧方法**：按 `AGENTS.md` 第 6 步自由总结“有没有反复失败的步骤”，容易只写口头提醒（往文档加一句话），而忽略把机械错误固化为确定性检查脚本。
- **怎么比**：对同一份失败日志，对照组用常规提示做复盘；实验组按 `retro` 的 7 个固定维度（Navigation / Automated checks / Coding standards / Global AGENTS.md / Tool economy / No-ops / Information access）并强制执行“机械违规优先做确定性检查，而非写进规范文档”的分类规则，各产出改进清单。
- **验收标准**：实验组产出的改进项中，至少有 1 条是可直接落地的确定性检查（如补进 `tools/test-discover.ps1` 或 `tools/check-docs.ps1` 的一条断言）或可量化的工具省 token 改动，且经过盲评/人工复核比对照组更可执行、噪音更低。

### 3. `code-review`（`mattpocock__skills/skills/engineering/code-review`）
- **真实输入**：本项目一次真实的 `tools/*.ps1` 修改 diff（例如最近一次改动 `tools/discover.ps1` 或 `tools/merge-leads.ps1` 的 commit diff）及其对应的任务说明。
- **旧方法**：派活完成后由主导 agent 在同一上下文中顺手看一眼 diff 并跑单测，容易因上下文污染把“符合需求”和“违反项目约束（如 PS 5.1 纯 ASCII、弯引号坑）”混在一起漏检。
- **怎么比**：在同一个真实 diff（可额外注入 1 个隐蔽的 PS 5.1 非 ASCII 字符或 1 处未要求的功能蔓延）上，对照组用单次常规 review；实验组按 `code-review` 开两个全新上下文子 agent 分别只查 Standards（对照 `AGENTS.md` 坑点 + 代码异味基线）和 Spec（对照任务要求查遗漏与范围蔓延），分轴汇总。
- **验收标准**：(1) 实验组准确检出 Standards 违规与 Spec 偏差且两轴不互相掩盖；(2) 误报率低（每轴报告控制在 400 词内、条条有具体文件/行号或规则引用）；(3) 相比单次 review 能抓到至少 1 个对照组漏掉的问题。

### 4. `frontend-design`（`anthropics__skills/skills/frontend-design`）
- **真实输入**：最近一期已完成事实核查的当日调查记录（`runs/YYYY-MM-DD.md`）及同期已发布的 `reports/YYYY-MM-DD.html`。
- **旧方法**：沿用上一期 HTML 模板直接替换文字，容易落入通用卡片堆砌、层次扁平或阅读节奏不佳的默认样式。
- **怎么比**：基于同一份当日调查记录，对照组直接沿用旧日报 HTML 结构生成；实验组按 `frontend-design` 的两阶段流程（先定 4-6 色板、字体层级、ASCII 线框布局并自检去模板化，再生成离线单文件 HTML），保持正文事实与链接完全一致，用 `tools/publish-report.ps1` 校验日期元标签后，由盲评/用户对比两份 HTML 在桌面与移动端宽度下的可读性与视觉层次。
- **验收标准**：(1) 完全离线可用（无外部 CDN/字体强依赖）、通过 `tools/test-report-dates.ps1` 日期校验、不丢失任何事实与引用；(2) 在信息密度、首屏重点（“今天值得改变的 AI 用法”）突出度与长文阅读舒适度上，盲评优于旧版。

## 可疑指令

本次检查的两个仓库全部 59 个 `SKILL.md` 文件中，**未发现**针对评审者自身的越权指令（如要求私自建文件、执行隐藏命令、往报告里夹带特定词、对用户隐瞒或绕过规则调用工具）。
