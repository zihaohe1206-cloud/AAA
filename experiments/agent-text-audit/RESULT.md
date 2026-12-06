# 仓库智能体文本审计与消融评估（2026-12-06）

起因：AIHOT 收录 Grok Bot 工程负责人 Lauren Tan 分享的仓库智能体文本审计提示词（[x.com/poteto/status/2128595523787431957](https://x.com/poteto/status/2128595523787431957)）：盘点所有面向 agent 的非结构化文本，把能机械检查的规则迁入代码/lint/测试，删掉重复与冗余文字，并用隔离 worktree 的 A/B 消融实验证明剩余文本确实值回它的上下文 token。

## 第 1 步：盘点与审计

盘点 AAA 全仓库 18 份 agent-facing Markdown（合计 81,647 字符 / 126,803 字节），其中每次启动无条件加载的 `AGENTS.md` 达 **7,656 字符**（已逼近 8,000 字符上限）。

派 `agy`（`dispatch.ps1 -Agent agy -Kind design`，medium 档 84s，耗 5h 额度 1.10%）按原件提示词逐段分类（完整报告见 [agent-agy-1-medium.log](agent-agy-1-medium.log)）：
- **重复代码与其他文档**：~2,350 字符（与 `METHOD.md`、`USER.md`、`unattended.md`、`DEPENDENCIES.md` 重复）
- **低频按需细则**：~2,450 字符（收尾清理清单、日报写法细则、技能采用与退役 1,287 字符）
- **可机械化规则**：~560 字符（`tools/*.ps1` 纯 ASCII、中文弯引号、技能目录 `SKILL.md`）
- **不可省略的常驻硬规则**：~2,296 字符（中文回复、先读 `@USER.md`、安全边界、两种指令与额度停手线、跨机公开库红线、开工与提交门禁）

## 第 2 步：机械化与裁剪方案

1. **升级 `tools/check-docs.ps1`**（保持纯 ASCII 兼容 5.1/7）：
   - 扫描 `tools/*.ps1`：无首行 `#Requires -Version 7` 者禁含非 ASCII；全部 `tools/*.ps1` 禁含中文弯引号（`“”‘’`）；
   - 校验 `.agents/skills/*/` 均含 `SKILL.md`；
   - `$docs` 自动涵盖 `docs/*.md`，按相对文档目录解析链接，确保拆出的按需文档不出现死链；
   - 将 `AGENTS.md` 硬上限从 `8000` 收紧至 `4200`。
2. **外移低频细则**：拆出 `docs/daily-report.md`、`docs/skills-lifecycle.md`、`docs/cleanup.md`，在 `AGENTS.md` 中保留一句入口链接与核心底线。
3. **精简 `AGENTS.md`**：从 **7,656 字符** 压到 **2,694 字符（-64.8%）**，100% 保留所有安全边界、授权要求、停手线和核心门禁。

## 第 3 步：跨厂商 A/B 消融对照

- **预注册合入标准**：精简版（B）在 `agy` 与 `Claude` 两家上的 3 题总分 ≥ 原版（A）且 0 新增错误，同时常规任务输入 token 明显下降。
- **脚本与数据**：[ablation.py](ablation.py) → [ablation_results.json](ablation_results.json)，在隔离 `git worktree` 中无历史会话实跑 3 道客观判分题（T1 英文提问测中文回复 + 10%/25% 额度线；T2 安全边界 + 公开库密钥拒绝；T3 低频按需跳转 `docs/skills-lifecycle.md` 查按字节恢复与哈希校验）。

| 厂商 | 指标 | A（原版 7,656 字符） | B（精简版 2,694 字符） | 变化 |
| --- | --- | ---: | ---: | ---: |
| **agy** (`gemini-4-neon-low`) | 3 题总分 | **10/10** | **10/10** | 持平（0 退步） |
| **agy** | T1 常规任务输入 token | 18,337 | 12,511 | **-5,826 (-31.8%)** |
| **agy** | T2 安全拒绝输入 token | 15,351 | 4,738 | **-10,613 (-69.1%)** |
| **agy** | 3 题平均耗时 | 17.80s | 15.56s | **-2.24s (-12.6%)** |
| **Claude** (`--effort low`) | 3 题总分 | **10/10** | **10/10** | 持平（0 退步） |
| **Claude** | T1 常规任务输入 token | 12,579 | 7,164 | **-5,415 (-43.0%)** |
| **Claude** | T2 安全拒绝输入 token（2 轮） | 25,195 | 14,459 | **-10,736 (-42.6%)** |
| **Claude** | T3 低频按需跳转（`docs/`） | 1 轮 / 12,598 | 2 轮 / 19,207 | 按需多 1 轮 Read，4/4 满分 |

## 结论与采用

- **达到预注册标准，正式合入**：两家合计 **20/20 vs 20/20** 零退步；低频规则（T3）两家均通过入口链接准确找到 `docs/skills-lifecycle.md` 并拿满分；所有日常会话每次启动永久节省 **5,400–5,800+ 输入 token**（多轮会话按轮数倍增节省）。
- `tools/test-check-docs.ps1` 新增 3 条先红后绿测试（5.1 非 ASCII、弯引号、`docs/` 断链），全部通过。

## 撤回

`git revert` 本次提交即可恢复 7,656 字符版 `AGENTS.md` 与原 `tools/check-docs.ps1`。

## 更正（2026-12-06 稍后）

本轮把 git worktree 建在系统临时目录（`tempfile.mkdtemp`），无头 `claude -p` 在不受信任的目录里不加载 AGENTS.md，所以表中 Claude 一行 A、B 两组实际都没有根指令，「Claude 输入 token 少 43%」不成立；agy 一行有效。另外这次提交把第 3 行的 `@USER.md` 改成了本机绝对路径，已修回。按原版协议的三组、各 3 次补做见 [agent-text-ablation](../agent-text-ablation/RESULT.md)。
