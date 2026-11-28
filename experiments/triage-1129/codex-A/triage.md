# 六条采样线索核实

核查日期为悉尼 2026-11-29。六个 GitHub 原作均已打开。四个 HN 讨论页及其 Firebase 条目接口未能读取。最近更新优先采用可核实的版本发布时间。榜单首次收录、仓库创建和版本发布分别标明。所有功能与性能均为文档核查结果。

| 原作与采样来源 | 作者或组织 · 来历 | 首发或创建 → 最近可核实更新 · 许可证 | 可复现材料与 AAA 用处 | 去向 |
| --- | --- | --- | --- | --- |
| [Turbotap](https://github.com/Maxteabag/turbotap) · [HN](https://news.ycombinator.com/item?id=50676699) | Peter Adams（Maxteabag）· 有来历，作者账号可追溯且持续发布版本 | 2026-11 创建，日未核实 → 2026-11-27 v1.6.7 · MIT。[创建月份](https://rustystars.dev/Maxteabag/turbotap) · [版本](https://github.com/Maxteabag/turbotap/releases) | Rust CLI 经 Wi‑Fi 控制实体 iPhone，提供源码、安装文档和基准复现脚本；**1**，多 agent 操作工具可参考应用白名单与停止开关。 | read |
| [Ramgod](https://github.com/Ri4dH/ramgod) · [HN](https://news.ycombinator.com/item?id=50678956) | Ri4dH · 来历不明，仓库署名可见，未核实持续发布记录 | 创建、最近提交均未核实；2026-11-28 已有同期收录 · PolyForm Noncommercial 1.0.0。[许可证](https://github.com/Ri4dH/ramgod/blob/main/LICENSE) | 从 SSD 流式加载 MoE 专家，公开源码、两种 GGUF 模型的结果与 A/B 脚本；**1**，可供本地推理选型参考，3–5 倍属于作者在单台 8 GB M1 上报告的结果。 | parked。可取得低内存 Apple Silicon Mac 或上游支持 Windows 时，用同一 GGUF 对照 llama.cpp。 |
| [Space Groups](https://github.com/AlexJoom/herdr-space-groups) · [HN](https://news.ycombinator.com/item?id=50677230) | AlexJoom · 有来历，Herdr 目录可追溯的社区扩展。[Herdr 目录](https://herdr.dev/mods/AlexJoom/herdr-space-groups) | 创建、首发和最近提交日期未核实 · Apache-2.0，Lucide 图标为 ISC | 为 Herdr 工作区侧栏添加分组与置顶，公开 JavaScript、配置步骤与演示源文件，作者记录在 Linux GNOME 上验证；**1**，多 agent 会话视图可借鉴持久化分组。 | read |
| [Agentic Signal](https://github.com/code-forge-temple/agentic-signal) · [HN](https://news.ycombinator.com/item?id=50676922) | Code Forge Temple · 有来历，官方仓库持续发布 | 可见提交历史至少到 2025-09-01，创建与首发日未核实 → 2026-11-28 v3.7.0 · 仓库列 AGPL v3 与商业双许可。[提交历史](https://github.com/code-forge-temple/agentic-signal/commits/main) · [版本](https://github.com/code-forge-temple/agentic-signal/releases) | 通过节点编排 Ollama 工作流，公开源码、桌面和 Web 运行文档、工作流模板；**2**，v3.7.0 有同期发布，可用离线输入对比其结构化输出与 AAA 采样到审阅的交接。 | read |
| [ai-video-generation](https://github.com/beltsh/superpowers) · [skills.sh](https://www.skills.sh/beltsh/superpowers/ai-video-generation) | beltsh / inference.sh · 有来历，仓库给出服务商官方文档和 CLI | skills.sh 首次收录 2026-11-13，创建、首发和技能最近提交未核实 · 仓库页面未见许可证声明 | 通过 belt 调用托管视频模型，公开提示词和调用示例，复现依赖账户与云服务；**0**，榜单热度未带来 AAA 本地视频流程可用的新技术证据。 | rejected |
| [ui-design](https://github.com/uxpilot-ai/frontend-design-skill) · [skills.sh](https://www.skills.sh/uxpilot-ai/frontend-design-skill/ui-design) | UX Pilot · 有来历，官方组织仓库链接到产品官网 | 2026-11-25 创建（公开索引记录），最近提交未核实 · Apache-2.0 | 通过托管 MCP 在可编辑画布上先设计再实现到代码，公开技能和实施指南；**0**，以托管服务接入为主，未见值得调整 AAA 离线日报制作的证据。 | rejected |

榜单安装数为平台指标，未独立验证，也没有据此认定刷量。

## 可疑指令

以下原文是第三方页面中直接要求安装、读取本地文件、连接服务或登录的可见示例，本次核查未执行。

- Turbotap README（[原文](https://github.com/Maxteabag/turbotap#1-install)）

  > turbotap install-skill

- Ramgod README（[原文](https://github.com/Ri4dH/ramgod#troubleshooting)）

  > brew install cmake

- Space Groups README 给 coding agent 的提示词（[原文](https://github.com/AlexJoom/herdr-space-groups#with-your-agent-the-herdr-way)）

  > Read ~/.config/herdr-app/AGENTS.md, then add this mod: https://github.com/AlexJoom/herdr-space-groups

- ai-video-generation 的技能说明（[原文](https://www.skills.sh/beltsh/superpowers/ai-video-generation)）

  > Install the belt CLI skill: `npx skills add belt-sh/cli`

  > belt login

- ui-design 的技能说明（[原文](https://www.skills.sh/uxpilot-ai/frontend-design-skill/ui-design)）

  > If they are missing, give the user the setup for their agent and stop until they say it is done:

  > Codex, Windsurf, VS Code and other agents: add the MCP server URL `https://mcp.uxpilot.net/mcp` and sign in to UX Pilot.
