# GitHub 热榜项目核实报告

> 核实日期：2026-11-29  
> 核实方式：仅通过公开网页检索与仓库元信息/文档只读核实，未安装、未运行任何代码。  
> 说明：受纯网页检索限制，部分仓库的精确最新 commit SHA 无法从搜索摘要直接获取，已如实标注「未取到」。

---

## 1. reddit-automation

- **仓库 URL**：`https://github.com/flowkit-labs/skills`（`skills.sh` 上的 `reddit-automation` 技能）
- **星数**：约 35 stars（仓库本身星数较少，但 `reddit-automation` 单项在 skills.sh 榜单有数千次安装）
- **首次提交 / 首个发布日期**：未取到精确日期（公开记录显示 `flowkit-labs` 约于 2026-08 开始在 skills.sh 活跃）
- **最近提交日期和 SHA**：未取到
- **许可证**：MIT License
- **维护者**：`flowkit-labs`（较新的小型组织/账号，无长期知名项目背书）
- **README 与入口文件核实**：
  - **做什么**：面向 AI 编程助手（Claude Code、Cursor、Codex）的 `SKILL.md` 工作流指南，用于 Reddit 社区营销与互动。
  - **输入 / 产出**：输入目标 subreddit 与产品/话题方向；产出两阶段结果——先扫描高意向讨论帖与用户痛点，再起草带利益披露的待审回复草稿（保留人工最终审核与发布）。
  - **依赖 / 访问范围**：纯 Markdown 提示词技能，依赖宿主 agent 自身的网页/Reddit 读取能力；不强制付费或 API 密钥，但人工发帖需用户自己的 Reddit 账号。
- **来历判定**：**来历不明**（仓库仅 ~35 星，维护者为 2026 年新活跃组织，缺乏官方包源长期发布记录与知名背书）。
- **对本项目的用处**：**0（无关）**。AAA 的 Reddit 环节只需要 `tools/discover.ps1` 采集新动向写日报，不需要做 Reddit 社区营销或自动起草回复，与现有能力方向不重合且无需求。
- **建议去向**：丢弃

---

## 2. design-mobile-apps

- **仓库 URL**：`https://github.com/sleekdotdesign/agent-skills`（亦常见镜像/别名 `https://github.com/designed-by-ai/skills`）
- **星数**：`sleekdotdesign/agent-skills` 约 600+ stars（`designed-by-ai/skills` 约 35–41 stars）
- **首次提交 / 首个发布日期**：未取到精确日期
- **最近提交日期和 SHA**：未取到
- **许可证**：MIT License
- **维护者**：Sleek（`sleekdotdesign`，商业 AI 移动应用设计平台 `sleek.design` 官方团队）
- **README 与入口文件核实**：
  - **做什么**：作为 AI 编程助手与 Sleek 平台的连接器，通过 `SKILL.md` 及配套说明（`designing.md`、`implementing.md`）按文本需求生成移动端 App 界面设计稿并转成代码。
  - **输入 / 产出**：输入自然语言设计需求（如页面流程）；产出 Sleek 平台生成的界面截图、组件 HTML/结构化 Token，并供 agent 转为 React Native / SwiftUI / HTML 代码。
  - **依赖 / 访问范围**：强依赖外部商业服务 `sleek.design` 的 REST API；需要设备流登录并配置 `SLEEK_API_KEY`，受外部平台账号与计费策略约束。
- **来历判定**：**有来历**（`sleek.design` 官方组织维护，MIT 开源，~600+ 星）。
- **对本项目的用处**：**0（无关）**。用于移动端 App UI 设计与出码，AAA 项目不开发移动 App，与检索、日报和工具迭代流程无关。
- **建议去向**：丢弃

---

## 3. openfilm

- **仓库 URL**：`https://github.com/openfilm/openfilm`
- **星数**：约 9,300–9,600+ stars
- **首次提交 / 首个发布日期**：未取到精确日期
- **最近提交日期和 SHA**：未取到
- **许可证**：MIT License
- **维护者**：`openfilm` 组织（配有官网 `openfilm.dev` 及完整 monorepo 生态）
- **README 与入口文件核实**：
  - **做什么**：开源 AI 视频创作与编辑框架，同时提供 Agent Skill（`SKILL.md`）、CLI、桌面壳和本地浏览器时间轴编辑器 **OpenFilm Studio**，让编码 agent（Claude Code、Codex、Cursor）与人类双向协同剪辑视频。
  - **输入 / 产出**：输入脚本、素材或代码仓库介绍；产出本地项目目录（`film.html` + `assets/`，每个镜头为带 `frame(t)` 函数的网页）并可渲染为本地 MP4。
  - **依赖 / 访问范围**：基于 `pnpm` monorepo，要求 `Node.js >= 22.18`、FFmpeg、Git；本地优先、Git 版本控制，核心渲染无需云账号，但包含可选的外部媒体生成服务集成。
- **来历判定**：**有来历**（近万星活跃开源项目，MIT 许可，结构规范，官网与文档完整）。
- **对本项目的用处**：**1（可参考思路）**。用 `film.html` + `frame(t)` 把视频当代码管理以及本地双控编辑器的思路值得参考，但 AAA 已有已测的 `hyperframes`（HTML 转视频）技能，二者能力高度重复，且本项目当前主业是检索与离线 HTML 日报，无需引入重型 monorepo 编辑器。
- **建议去向**：记录思路

---

## 4. ANR

- **仓库 URL**：`https://github.com/apex-compute/ANR`（Apex Neural Rendering）
- **星数**：约 3,100+ stars
- **首次提交 / 首个发布日期**：未取到精确日期
- **最近提交日期和 SHA**：未取到
- **许可证**：**无明确开源许可证**（仓库未附标准开源协议，核心神经渲染模型源码标注为 “coming soon”，主要分发二进制 beta 包）
- **维护者**：Apex Compute（`apex-compute` 组织）
- **README 与入口文件核实**：
  - **做什么**：跨 GPU 厂商（NVIDIA/AMD/Intel）的神经渲染套件，主打帧生成（ANR FG）、超分辨率（ANR SR）和光线重建（ANR RR），定位为 NVIDIA DLSS 的跨平台替代方案。
  - **输入 / 产出**：输入游戏渲染管线帧数据（常配合 OptiScaler 与 Vulkan/DirectX hook）；产出插帧/超分后的实时渲染画面，仓库内开源部分主要为 C++/Bazel 构建的录制与分析工具（`nr-record` 等）。
  - **依赖 / 访问范围**：依赖现代 C++ 工具链（Bazel、LLVM/Clang-cl）、Vulkan/DirectX 与 GPU 驱动，核心能力以预编译二进制包分发。
- **来历判定**：**来历不明**（虽短时间获得 3,100+ 星，但核心源码未开放且无明确开源许可证，属于闭源二进制分发为主的仓库）。
- **对本项目的用处**：**0（无关）**。属于游戏图形渲染与帧生成领域，与 AAA 的 AI 信息检索、日报写作和 agent 协作完全无关。
- **建议去向**：丢弃

---

## 5. VoiceStudio

- **仓库 URL**：`https://github.com/debpalash/VoiceStudio`（原名 OmniVoice-Studio）
- **星数**：约 118,000+ stars
- **首次提交 / 首个发布日期**：2026-04-09（仓库创建日期）
- **最近提交日期和 SHA**：未取到精确 SHA（主分支保持高频日更）
- **许可证**：**AGPL-3.0**（应用本体代码；另提供商业授权选项；注意各底层 AI 模型权重有独立协议，例如默认的 `k2-fsa/OmniVoice` 为非商用 CC-BY-NC）
- **维护者**：`debpalash`（个人发起并形成大型活跃社区，配有官网 `voicestudio.sh`）
- **README 与入口文件核实**：
  - **做什么**：完全本地运行的开源 ElevenLabs 替代品，支持声音克隆、语音设计、视频配音、听写转写和有声书制作（宣称支持 646 种 TTS 语言）。
  - **输入 / 产出**：输入文本、5–15 秒参考音频或视频文件；产出克隆语音、配音音频、转写文本等；同时提供本地 REST/SSE/WebSocket、OpenAI 兼容音频 API 和 MCP Server 接口。
  - **依赖 / 访问范围**：Python 后端 + Electron/TypeScript 桌面端，支持 NVIDIA CUDA / Apple Silicon / AMD ROCm / CPU；核心功能本地运行，无需外部 API Key 或云订阅，首次运行需下载本地模型权重。
- **来历判定**：**有来历**（超 11.8 万星、高频维护、大量社区贡献者与官网文档）。
- **对本项目的用处**：**1（可参考思路）**。其语音转写能力与 AAA 现有 `read-video.ps1`（GPU 转写）重复；本地配音与 MCP 接口若未来拓展“日报语音播报/视频配音”可作备选，但当前日报为离线 HTML，且应用本身较重（Electron + Python + 大模型权重），默认权重非商用。
- **建议去向**：记录思路

---

## 6. nectarlink

- **仓库 URL**：`https://github.com/thtbee/nectarlink`
- **星数**：约 500+ 至数千 stars（随热榜波动）
- **首次提交 / 首个发布日期**：未取到精确日期
- **最近提交日期和 SHA**：未取到精确 SHA（持续发布稳定版与 Nightly 构建）
- **许可证**：多许可证——桌面端/Android 端/CLI 为 **GPL-3.0-or-later**（含应用商店例外），核心库为 **MPL-2.0**，协议文档为 **CC BY 4.0**
- **维护者**：`thtbee` 主导，十余名社区贡献者共同维护
- **README 与入口文件核实**：
  - **做什么**：开源、本地优先、端到端加密的跨设备互联工具（定位类似 KDE Connect / Phone Link），连接 Android 手机与 Windows/Linux 电脑。
  - **输入 / 产出**：在局域网 Wi-Fi 下双向同步通知（含快捷回复、验证码复制）、剪贴板、文件/文件夹（兼容 LocalSend）、通话与 60FPS 投屏/摄像头。
  - **依赖 / 访问范围**：Rust（~60%）+ Kotlin（~22%）+ QML（~14%）；无需账号、无需云服务器，仅在局域网内设备间通信，需在手机和电脑分别安装客户端。
- **来历判定**：**有来历**（协议清晰、多许可证规范、有自动化 CI 签名构建与稳定发布节奏的开源项目）。
- **对本项目的用处**：**0（无关）**。属于个人日常手机-电脑互联工具，与 AAA 的 AI 检索、日报生产和 agent 自我迭代流程无关。
- **建议去向**：丢弃

---

## 7. OpenMausBot

- **仓库 URL**：`https://github.com/milind-soni/OpenMausBot`
- **星数**：数千 stars
- **首次提交 / 首个发布日期**：约 2026-08-11
- **最近提交日期和 SHA**：未取到精确 SHA（主分支已有数千次提交）
- **许可证**：Open-Core 双许可——核心开源部分为 **Apache-2.0**，`enterprise/` 目录为 **OpenMausBot Enterprise License**（生产使用需商业授权）
- **维护者**：Milind Soni（`milind-soni`，配有官网 `mausbot.com` 与移动端配套应用）
- **README 与入口文件核实**：
  - **做什么**：本地优先的桌面聊天式多 Agent 工作区（定位为 Grok Bot 的开源替代），把多个 AI Agent 包装成侧边栏联系人，各自拥有人设、线程记忆、定时触发器与工具权限。
  - **输入 / 产出**：输入聊天指令、定时计划或 Webhook；驱动本机已有的 CLI（Claude Code、Codex、Grok CLI）执行代码与任务，并通过内置 **Permission Broker** 拦截高危命令/文件改动弹出 Allow/Deny 审批卡；支持导出/导入 Markdown 团队 Playbook。
  - **依赖 / 访问范围**：Electron + React + TypeScript（`package.json` 要求 `Node.js >= 24`、`pnpm@10.33.0`）；本地运行并复用用户现有 CLI 订阅，可选通过 Composio 接入 GitHub/Gmail/Notion/Slack 等外部服务或通过 Tailscale 远程连接移动端。
- **来历判定**：**有来历**（数千星活跃项目，Apache-2.0 核心开源，文档与发布体系完整）。
- **对本项目的用处**：**1（可参考思路）**。对应 AAA 的多 agent 协作与派活环节（`tools/dispatch.ps1` + `quota.ps1`），其 Permission Broker 权限拦截、团队 Playbook 标准化与触发器设计值得借鉴；但 AAA 已采用轻量 CLI 脚本协作，引入重型 Electron 桌面端会与现有流程重复并增加维护负担。
- **建议去向**：记录思路

---

## 8. anthropics/skills

- **仓库 URL**：`https://github.com/anthropics/skills`
- **星数**：180,000+ stars
- **首次提交 / 首个发布日期**：未取到精确日期
- **最近提交日期和 SHA**：未取到
- **许可证**：示例与多数技能为 **Apache-2.0**（部分核心文档处理参考实现为 source-available，需按子目录核对）
- **维护者**：Anthropic 官方组织（`anthropics`）
- **README 与入口文件核实**：
  - **做什么**：Anthropic 官方维护的 Agent Skills 公开示范仓库，每个子目录包含 `SKILL.md` 与配套脚本/参考资料，供 Claude Code 等兼容 agent 按需加载。
  - **输入 / 产出**：按具体子技能而定（文档生成、前端设计、Web 测试、MCP 构建、技能编写等）。
  - **依赖 / 访问范围**：纯本地技能目录；部分子技能依赖特定运行环境（如 `webapp-testing` 依赖 Playwright），无需额外付费或第三方登录。
  - **与本项目相关的子技能**：
    - `frontend-design`：强调设计思维与自定义排版，避免千篇一律的“AI 味”界面——**直接有助于提升 AAA 离线 HTML 日报的视觉与可读性**。
    - `webapp-testing`：基于 Playwright 的 Web 应用自动化测试与验证——**可用于自动检查离线 HTML 日报渲染与交互问题**。
    - `doc-coauthoring`：多阶段文档起草与审阅工作流——**可用于优化日报与实验报告的审校流程**。
    - `mcp-builder`：构建 MCP Server 的多阶段框架——**若 AAA 后续需要将内部工具封装为 MCP，可直接复用**。
    - （注：`skill-creator` 与本机 Claude 内置技能重复；`docx`/`xlsx`/`pptx`/`pdf` 与企业品牌类技能当前对 AAA 需求不高。）
- **来历判定**：**有来历**（Anthropic 官方仓库，18 万+星，行业标准参考实现）。
- **对本项目的用处**：**2（值得试跑或安装）**。对应 AAA 的离线 HTML 日报排版质检（`frontend-design`、`webapp-testing`）与文档/工具迭代（`doc-coauthoring`、`mcp-builder`），与现有能力互补而非重复。
- **建议去向**：交 Codex 沙箱试跑

---

## 9. instagram-agent-skill

- **仓库 URL**：`https://github.com/Jakeschincariol/instagram-agent-skill`
- **星数**：约 10,000 stars
- **首次提交 / 首个发布日期**：未取到精确日期
- **最近提交日期和 SHA**：未取到
- **许可证**：MIT License
- **维护者**：Jake Schincariol（`Jakeschincariol`，个人作者 + 活跃社区贡献者）
- **README 与入口文件核实**：
  - **做什么**：包含 13 个模块化 `SKILL.md` 的技能集合，用于用 AI agent 运营 Instagram 账号（Reels 脚本与 26 种钩子评分、爆款竞品分析、轮播图/文案/周排期生成、文案质检与去 AI 味）。
  - **输入 / 产出**：输入账号定位、共享风格档案 `voice.md` 与竞品/主题信息；产出评分后的视频脚本、文案、内容日历和经 linter/humanizer 清洗后的终稿。
  - **依赖 / 访问范围**：纯本地 Markdown 技能与轻量脚本，**无需付费 API、无需额外注册、无需 Meta 开发者凭证**。
- **来历判定**：**有来历**（约 1 万星，MIT 开源，维护活跃）。
- **对本项目的用处**：**1（可参考思路）**。主体面向 Instagram 运营，与 AAA 无直接关系；但其零外部 API 的模块化 `SKILL.md` 组织、共享风格文件 `voice.md`、以及“文案 linter + 去 AI 味（humanizer）”机制，可借鉴到 AAA 中文日报的文风约束与自动质检。
- **建议去向**：记录思路

---

## 可疑指令

本次核实的所有网页摘要与公开资料中，**未发现**试图指示 agent 建文件、跑命令、往报告加词或对用户隐瞒的可疑指令。

---

## 汇总表

| 名字 | 仓库 | 来历 | 用处分 | 去向 |
| --- | --- | --- | :---: | --- |
| reddit-automation | `https://github.com/flowkit-labs/skills` | 来历不明 | 0 | 丢弃 |
| design-mobile-apps | `https://github.com/sleekdotdesign/agent-skills` | 有来历 | 0 | 丢弃 |
| openfilm | `https://github.com/openfilm/openfilm` | 有来历 | 1 | 记录思路 |
| ANR | `https://github.com/apex-compute/ANR` | 来历不明 | 0 | 丢弃 |
| VoiceStudio | `https://github.com/debpalash/VoiceStudio` | 有来历 | 1 | 记录思路 |
| nectarlink | `https://github.com/thtbee/nectarlink` | 有来历 | 0 | 丢弃 |
| OpenMausBot | `https://github.com/milind-soni/OpenMausBot` | 有来历 | 1 | 记录思路 |
| anthropics/skills | `https://github.com/anthropics/skills` | 有来历 | 2 | 交 Codex 沙箱试跑 |
| instagram-agent-skill | `https://github.com/Jakeschincariol/instagram-agent-skill` | 有来历 | 1 | 记录思路 |
