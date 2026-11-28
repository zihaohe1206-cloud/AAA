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

## 断点

调研完成，规划待用户选定后开工。下一入口：规划第 1 步。
