# Personal Agent 调研（2026-11-29）

起因：用户转来小墨同学的推文（x.com/xiaomovps/status/2123440585235382523），问本项目和 personal agent 像不像、能不能往那边改。用户要求先弄清楚再规划。

## 读了什么

| 来源 | 类型 | 读法 |
|---|---|---|
| 小墨推文 | 二手总结 | 内置浏览器读全文 |
| [Hermes Agent](https://github.com/NousResearch/hermes-agent) + docs（memory、skills、cron、security、bot-mode） | 原作 | 子 agent 抓取，部分页面截断后由模型摘要 |
| [OpenClaw](https://github.com/openclaw/openclaw) + docs（architecture、security、skills、automation、heartbeat、clawhub） | 原作 | 同上；memory 页未找到链接，没读 |
| [Linger](https://github.com/simplexai-labs/linger) README + [AlphaSignal 报道](https://alphasignal.ai/news/simplexai-s-linger-runs-a-full-ai-agent-on-your-pc-for-free) | 原作 + 报道 | 同上；LICENSE 没读 |
| [Mem0 对比 OpenClaw/Hermes 记忆](https://mem0.ai/library/integrations/openclaw-vs-hermes-agent-memory-comparison) | 厂商文章（卖记忆层，有偏） | 同上 |
| [LessWrong: My private personal agent](https://www.lesswrong.com/posts/ddgA87uvXSsWDfu2a/my-private-personal-agent) | 个人实践 | 同上 |
| Anthropic《Building Effective Agents》 | 推文推荐 | 未重读，按已知内容：先用最简单方案，workflow 能解决就别上多 agent |

没核实：各家星数、CVE、Linger 的 LoCoMo 95% 和 Claude-class 说法（均为自述）。

## Personal Agent 是什么

几家原作的共同点归纳成一句话：**一个只属于你、长期在线的 agent。它记得你，会主动做事，在你的边界内行动。底下的模型和 harness 可以换。**

它和 Claude Code、Codex 这类 coding agent 的区别不在模型，而在外面那层：

| 层 | coding agent | personal agent | 原作中的做法 |
|---|---|---|---|
| 生命周期 | 一次会话，用户发起 | 常驻进程，一直在 | OpenClaw 单个 Gateway 守护进程；Hermes `hermes gateway` |
| 入口 | 终端 / IDE | 用户已有的聊天渠道 | 两家都接 Telegram、WhatsApp、Slack 等 20+ 渠道，陌生人需配对码 |
| 记忆 | 项目说明文件 | 关于用户 + 关于自己，两份分开 | Hermes `USER.md` ≤1,375 字符、`MEMORY.md` ≤2,200 字符，会话开始冻结进系统提示（保住前缀缓存），超限报错由 agent 自己合并；OpenClaw 记忆文件 + 每日笔记 + FTS5/向量检索，每轮重注入，压缩前提醒 agent 先存笔记 |
| 主动性 | 无 | 定时任务 + 主动检查 | Hermes cron（每 60 秒 tick，每个任务新会话，可钉模型，无事不打扰的 `wakeAgent:false` 预检）；OpenClaw 把 heartbeat 并入 automations，默认每 30 分钟、无更新回 `NO_REPLY`，2026.8 删掉了"从对话里推断待办"的功能 |
| 自我改进 | 无 | 做完复杂任务后自己写/改技能 | Hermes `skill_manage` + 回合后后台复盘（可换便宜模型）；OpenClaw Skill Workshop 可撤销；Linger 夜间 Dreaming 按用户对消息的反应改规则 |
| 运行底座 | 本身 | 可插拔 | OpenClaw 把 Claude/Codex/本地模型当插件；Linger 一个 Room 里接 Claude Code、Codex、Pi |
| 安全 | 权限弹窗 | 一个 gateway 一条信任边界 | Hermes 审批模式 + 硬黑名单 + 子进程剥离密钥；OpenClaw 默认只绑 loopback，第三方技能当不可信代码 |

反复出现的失败模式：
- 记忆膨胀吃 token：OpenClaw 维护者说每轮 20–30% 输入是启动文件；Hermes 硬上限换来写满即报错。
- 借用户已登录的会话行动，权限随之继承（Linger "Another Me"）。
- 扩展层的防护能被 bash 绕过（LessWrong 作者自承）。
- 主动推送打扰：OpenClaw 删掉推断待办，改为显式任务 + `NO_REPLY`。

## 本项目对照

本项目已经是一个**建在现成 harness 之上、只做一个领域（AI 资讯与自我迭代）的 personal agent**，很多结构和原作是同一个思路：

| personal agent 部件 | 本项目对应物 | 状态 |
|---|---|---|
| 常驻指令（OpenClaw 也把 `AGENTS.md` 注入每个会话） | `AGENTS.md`、`METHOD.md` | 有 |
| 技能目录（OpenClaw 优先级里就有 `.agents/skills`） | `.agents/skills` + `start.ps1` 链接 | 有 |
| 自我改进 | "首要原则是自行迭代"、实验 RESULT、技能采用/退役 | 有，但靠人发起的轮次，不是每回合后台复盘 |
| 关于自己的记忆 / 会话检索 | `ledger.jsonl` + `knowledge.ps1 -Find`、`NEXT.md`、`runs/` | 有，且比 Hermes 的 2KB 丰富 |
| 关于用户的记忆 | 无共享文件；只有 Claude 私有 memory（目前只有空索引） | **缺** |
| 可插拔底座 | `dispatch.ps1` 派给 claude、codex、agy | 有，和 Linger 的 Room 同构 |
| 成本控制 | `quota.ps1`、停手线、按任务选档 | 有，比 Hermes 更细 |
| 定时 / 主动 | 无；要用户说"写日报" | **缺** |
| 推送渠道 | 桌面 HTML | **缺**手机端 |
| 从反馈学习 | 无；用户对日报的反应没有回流 | **缺** |
| 启动文件预算 | AGENTS+METHOD+NEXT+CATALOG+SOURCES 约 56 KB（UTF-8 字节） | 未设上限，未测 token 占比 |

## 规划

按《Building Effective Agents》和推文的建议，补缺口，不重写，也不加 gateway。每步都可单独验收和撤回：

1. **共享用户档案 `USER.md`**（仿 Hermes：有字数上限，分条，三家都读）。写用户已明确表达的偏好（两种指令、停手线、日报口味等），`AGENTS.md` 里指向它。验收：用 handoff-quiz 的方式让 codex、agy 新会话答用户偏好题。撤回：删文件和那一行。
2. **定时写日报 + 推送**（仿 Hermes cron：每次新会话、钉档位、无事则安静）。用本机定时任务在固定时间跑"写日报"，结束推送一条带桌面链接的通知；失败写断点。验收：一次无人值守运行产出日报和通知。前提：先确认无人值守时权限弹窗怎么处理，这一点由用户在各 agent 设置里决定，agent 不改。
3. **反馈回流**（仿 Linger Dreaming，但只做显式反馈）：用户对日报条目说"有用 / 不要"时记进账本（新 status），`-Interest` 和排序读它。验收：同一批候选，加反馈前后前 12 条的变化符合反馈。
4. **启动文件预算**：测一次新会话启动时这些文件的 token 占比，设上限；超出就把细则下沉到按需读取的文件（仿 skills 的渐进披露）。验收：前后各跑一次交接测验，分数不降。

**不做**：接聊天软件的 gateway、代管邮件/日历/Slack。这会碰到代发消息、继承登录态权限这些必须逐项问用户的边界，也超出用户 11-27 定的"两种指令"立意；要扩到这里需要用户先改立意。

## 补充：Pi、OpenDot、OpenAI Dots（同日第二轮）

| 项目 | 是什么 | 对本项目有用的点 | 来源 |
|---|---|---|---|
| **Pi**（earendil-works/pi，MIT，原作者 Mario Zechner，2026-04 并入 Earendil） | 极简终端 agent harness，不是 personal agent 本身。核心工具少，故意不做子 agent、plan mode、权限系统（推荐容器隔离）；MCP 以内置扩展提供 | 读 `AGENTS.md` 和 `.agents/skills`（Agent Skills 规范），本项目文件可直接被它加载；会话是可分叉的 JSONL 树；有 RPC（stdin/stdout JSONL）和 Node SDK 可嵌入；TypeScript 扩展能拦 `tool_call`、改每次请求的上下文、接管压缩。Linger 和 LessWrong 作者都拿它当底座 | [README](https://raw.githubusercontent.com/earendil-works/pi/HEAD/README.md)、[coding-agent README](https://unpkg.com/@earendil-works/pi-coding-agent/README.md) 及 extensions/skills/sdk/rpc/providers 文档 |
| **OpenDot**（ndunl075/opendot，Apache-2.0，v0.1.0 开发者预览，3 星） | 仿 ChatGPT Dots 的自托管 personal agent：Python 守护进程 + 本地 SQLite + 系统钥匙串；默认用 ChatGPT Plus/Pro 订阅登录 | 主要在 Windows 上测；任务逐步落盘，崩溃后从断点续跑不重复已完成动作；每次工具调用过规则（直接做 / 仅在明确要求时做 / 先问 / 交还），删外部数据、花钱、改密码永不代做；"模型不能批准自己的提议"；按任务和按天的额度预算。和本项目的边界、停手线、断点几乎同构 | [README](https://github.com/ndunl075/opendot)、[v0.1.0 release](https://github.com/ndunl075/opendot/releases/tag/v0.1.0) |
| **Open Dot**（composio-community/open-dot，738 星，未写许可证） | 另一个同名克隆：Mac 专用 Electron 应用，OpenAI API key + Composio 接 1,500 个应用 | 定时任务"只在应用开着时运行，Mac 睡着就跳过"——本项目做定时运行会遇到同一问题。本机是 Windows，不能直接用 | [README](https://github.com/composio-community/open-dot) |
| **OpenAI Dots**（2026-09-29 DevDay，Pro/Business Premium） | 每个 Dot 一台云端虚拟机，常驻、能同时做几件事、从反馈学习；经 ChatGPT、Slack、Teams 交互；接用户自己电脑默认关闭；用户不在场时有只读模式 | 行业方向是"agent 有自己的电脑、用户不在时收权"。本项目 agent 跑在用户电脑上，无人值守时应同样收权 | 二手报道：[SiliconANGLE](https://siliconangle.com/2026/09/29/openai-launches-dots-always-on-ai-agents-in-chatgpt-with-their-own-cloud-computers/)、[9to5Google](https://9to5google.com/2026/09/29/openai-dots-agent/)、[Al Jazeera](https://www.aljazeera.com/economy/2026/9/30/openai-launches-dots-personal-ai-assistant-built-to-handle-everything)；OpenAI 原文未读 |

没核实：Pi 当前版本号、能否用 Claude/ChatGPT 订阅登录（文档只写通用 OAuth，订阅能否用于第三方 harness 还取决于各家条款）、OpenDot README 说"没有安装包"而 release 附了 Windows 安装包的矛盾。

### 对规划的影响

- 第 2 步（定时写日报）加一条，仿 Dots 只读模式和 OpenDot 规则：**无人值守时只做检索、写本项目文件和本地提交，不推送、不发消息、不装依赖；遇到需要授权的步骤就写断点跳过**。错过的定时任务在下次开机时补跑或记录跳过，不能静默丢失（Open Dot 的坑）。
- 断点从"手写在当日记录"往 OpenDot 的逐步落盘靠：每步完成就写进当日记录的步骤表，重跑按表续做。这条可并入第 2 步。
- 新增候选第 5 步，优先级最低：**把 Pi 当第四个运行底座试一次**。它本来就读 `AGENTS.md` 和 `.agents/skills`，RPC 模式适合接进 `dispatch.ps1`。前提是有可用的模型额度（本地模型或允许第三方 harness 的 API），且不增加付费；没有就搁置。暂不用 Pi 自建 personal agent 层，理由同上：先用最简单的方案。

## 断点

调研完成，规划待用户选定后开工。下一入口：规划第 1 步。
