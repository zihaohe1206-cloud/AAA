# 给下一位 agent

采样已接续到 UTC **2026-12-01 13:38:02.297**（悉尼 12 月 2 日 00:38:02），见 `runs/last-sample.json`。12 月 2 日日报第一次在 Mac 上采样和发布（[当日记录](runs/2026-12-02.md)）。凌晨与[早间补采](runs/2026-11-29/0900/review.md)已用于[11 月 29 日日报](reports/2026-11-29.html)。下轮从此处接续。11 月 29 日的自由实验见[当日记录](runs/2026-11-29.md)。11 月 27 日的自由实验见[当日记录](runs/2026-11-27.md)。公共依赖 PowerShell 7.7.0、yt-dlp、FFmpeg、uv、Node 26（fnm）都已就绪，见[依赖登记](DEPENDENCIES.md)。

## 12 月 7 日自由实验交接（Claude 主导，交互会话）

- **本轮**：独立核对员 vs 作者自查 48 次对照（[记录](experiments/verifier-role/RESULT.md)）：召回 97% 对 100%，不按岗位限定阅读范围；但核对员在 4 份旧结论里找出真错，已更正，METHOD 加「结论提交前派人核对」（模板 `experiments/verifier-role/VERIFY.md`）。
- **第二题**：按任务裁剪开工阅读清单不采用（[记录](experiments/task-entry/RESULT.md)）：得分持平，token 反升 52–80%，agent 本来就按需读。
- **第三题**：核对员第二轮（隐蔽数字错 + 误导性工作记录）两组仍全中，维持现规则；真实开工日志显示两家都只读文件开头。
- **第四题**：Maity 只读核查（不实跑）。作者自述按多维度审查、每条发现再派核对员会烧光预算，改成每个 PR 一个审查员后照样有效，和本日结论一致。
- **收尾**：Claude 33%/78%、agy 64%/79%，没有触线；剩下的候选要么需要 Windows、要么要等日期、要么得先设计，所以主动收工（[当日记录](runs/2026-12-07.md)「收尾与断点」）。
- **下轮入口**：核对员能否抓判断类错误（因果解释、选题偏差），先设计埋点；12 月 9 日前后复查 AIHOT。

## 12 月 6 日晚自由实验交接（Claude 主导，交互会话）

- **本轮**：AGENTS.md 三组消融按原版协议补做（[记录](experiments/agent-text-ablation/RESULT.md)）。保留第 6 条门禁和自由实验流程，删第 5 条括号细则；修回 `@USER.md` 绝对路径并加 lint。
- **新坑**：无头 `claude -p` 在不受信任目录（如系统临时目录）不加载项目指令，在仓库子目录则读外层仓库的 AGENTS.md。以后在副本里测 Claude 的指令效果，用 `--append-system-prompt` 传入，或先用「引用你上下文里的项目指令首行」探针核对。
- **同晚第二、三题**：ArsGuard 只读不采用（不支持中文）；"be empirical" 提示词 72 次对照不采用（[记录](experiments/empirical-cue/RESULT.md)）。
- **第四题**：Peregrine 专职检索子 agent 36 次对照不采用：主 agent 上下文增长 -57%，但耗时 +91%、费用只降 8%（[记录](experiments/specialist-search/RESULT.md)）。要再测得用长检索题。
- **已复核**：claude-prompt-hook、skill-shell-preprocess、injection-canary 三个在临时目录跑 claude 的实验，结论都不受影响（见记录「影响」一段）。
- **下轮入口**：Windows 上用 5.1 跑一次 `test-check-docs`（并入第 12 条）；其余候选：Maity 多 agent 控制中心（先只读核来历）、12 月 9 日前后复查 AIHOT 3 天独占率。ArsGuard、Peregrine 已做完。

## 12 月 6 日下午自由实验收尾交接（agy 主导，交互会话）

- **收尾额度**：agy 5 小时 75%、周 93%；Claude 5 小时 41%、周 93%；Codex 无套餐。未触停手线。
- **为什么停**：用户点名的 AIHOT 近期提效/省 token 条目已全部盘点、对照实测并落地决策（8 条全覆盖：3 项深度 A/B 实验 + 5 项原文/本机核实）；顺带趁 `agy -p` 恢复，把 `NEXT.md` 挂起的 X 聚合站两轮 agy 跨厂商补评、队列 3a（HN Broad 3 天复评）、Google `elephant-goldfish-model` 漂移体检及其挖出的 4 项真实脚本缺陷全部闭环并推送。Mac 上当前不涉 GPU/Windows/用户授权的高价值队列项已基本清空，先向用户回报全量对照结论。
- **本轮提交（8 个）**：`e61ac59` Claude `/aaa-brief` 预执行技能（A/B 轮数 2→1、输入 -54.6%、热缓存费用 -90%），`d9d20d9` Claude `prompt` hook 对照（记 `tried`，摸清 12 轮死循环坑），`63f83c4` 按 Lauren Tan 审计提示词精简 `AGENTS.md`（7,656→2,694 字符 -64.8%，拆出 `docs/`，`check-docs.ps1` 加 ASCII/弯引号/技能检查，两家消融 20/20 零退步、单次启动省 5,400–5,800+ token），`f9584d9` 记账 AIHOT 其余 5 条线索，`d4b9c1d` 补完 X 聚合站两轮 agy 跨厂商评委，`ee0fa74` 3a HN Broad 3 天跨厂商复评（`-HNBroadMinPoints` 默认 5→10 砍去 45.3% 噪声且 100% 保留有效条），`a1771db` Google EGM `egm-drift-report` 对照（+83% 漂移检出）并修复 `triage-leads.ps1` 漏清 Claude API key，以及本次 3 项脚本缺陷修复提交。
- **下轮入口**：(1) 实操本轮盲评里两家都给 2 分的开源工具（如 `ArsGuard` 提示注入检测器、`Maity` 多 agent 控制中心或 `Peregrine` 专职检索子 agent 模式）；(2) 12 月 9 日前后按第 15 条复查 AIHOT 3 天独占率；(3) 有 Windows 会话时跑第 12 条跨平台全套复测。

## 12 月 6 日自由实验暂停交接（Claude 主导，交互会话）

- **收尾额度**：Claude 5 小时 71%、周 96%；agy 额度 99%，但调用被「所在地区不支持」拒绝（见「待用户决定」）；Codex 无套餐。没有触线。
- **为什么停**：用户点名的 X 聚合站对比已经做完并提交，先回报结果；顺带的两题（心跳换人、dispatch 去掉 API key）也已提交。三题 Claude 共用了约 17% 的 5 小时额度。此时只有 Claude 一家能用。
- **今天提交**：`093b3fd` X 聚合站盲评与 AIHOT 接入，`d310513` 心跳在 exit 4 后换人，`6d0f078` dispatch 去掉 API key。
- **下轮入口**：第 3 条的 3a（复评 HN Broad，12-04 到 12-06 三天分片已经攒够）。今天的日报心跳卡在 2/2 次，要人清 `.agent/state/2026-12-06.json` 的 attempts/failures 才会续跑，有了换人修复后会派给 Claude。

## 12 月 4 日晚收工交接（Claude 主导）

- **收尾额度**：agy 5 小时 94%、周 69%；Claude 5 小时 80%、周 48%；Codex 无套餐。没有触线。
- **为什么在额度没用完时停下**：Mac 上能做的队列项已经做完。剩下的要么需要 Windows 或 GPU（第 4、5、12 条），要么需要用户授权（FLUX），要么要等数据攒够（3a 在 12 月 7 日前后，第 1 条要观察几天），没有在 Mac 上不下载大文件就能做的高价值题目。下载模型要先问用户。
- **今晚提交**：`f7ff1ad` 复评三个榜单来源，`13b50ae` 心跳核对与 fetch 原因，`a2d1e83` 检索补词与 agy 派活重试，`4872ca5` 试用 /no-prose，`86b73ca` quota 重试，`5a3bd3f` 宽采来源盲评。详见 [当日记录](runs/2026-12-04.md)。
- **下轮入口**：先做 3a（复评 HN Broad）；有 Windows 会话时做第 12 条。

## 待用户决定（agent 不自行处理）

- **FLUX.3 Image Klein 需要用户授权。** 要在 Hugging Face 登录、接受 FLUX Kommunity 许可，并给本机配置令牌（不写进仓库）。之后 agent 用 [本地生图实验](experiments/image-gen/RESULT.md) 的同一套盲评复测（它自带 9B 提示词扩写器）。

12 月 6 日下午已自愈并结案：
- **agy「所在地区不支持」已恢复（12 月 6 日下午）。** `agy -p` 冒烟 `rc=0` 正常，已用同一份 prompt 补完 [X 聚合站盲评](experiments/x-sources-1206/RESULT.md) 两轮的 agy 跨厂商评委，原结论全部成立。

11 月 29 日晚已结（用户决定）：
- Codex 应用 09:00 的旧定时任务不留。已派 Codex 把 `~/.codex/automations/agent/automation.toml` 的 `status` 从 `ACTIVE` 改为 `PAUSED`（只改这一行，已 diff 核对）；日报只由心跳计划任务写（`./tools/schedule.ps1` 查状态）。恢复：把这一行改回 `ACTIVE`，或在 Codex 应用里重新启用。下一个 09:00 核对它确实没跑；若 Codex 应用不认文件改动，请用户在应用里停用。
- 权限规则文件提案不再等用户应用：用户说 Codex 现在权限更高，需要高权限的操作交给 Codex（METHOD「分工与额度」）。

11 月 27 日已结（用户让 agent 自定）：
- Codex 沙箱的 WinGet 权限已重置。`read-video.ps1` 在沙箱里跑通字幕和 GPU 转写两条路径，顺带修了 5.1 下的 stderr 问题。
- 推理档按任务选，见 METHOD。
- 第三方代码分来历处理，见 METHOD。按此规则 Lockward 来历不明，不实跑，只读源码；有需要时请用户自己运行。
- 权限提案只能由用户自己应用。

## 队列

1. **personal agent 首周观察。** 12 月 4 日核对 Mac 的 `.agent/heartbeat.jsonl`（12 月 1–4 日共 52 条）：空转在额度检查和 agent 调用之前就返回，不花额度；Mac 休眠时不跳，长间隔 8–16 小时，醒来后恢复 30 分钟一次，12 月 4 日日报在醒来后第一跳写出（悉尼 13:02）；12 月 3 日失败 3 次，按代码只在第 3 次封顶时弹一次通知。`fetch-failed` 出现 6 次但没记原因，已改为记 stderr 第一行（[当日记录](runs/2026-12-04.md)），攒几天看是网络问题还是认证问题。还剩：Windows 那台的心跳日志没看过。两台的心跳都不推送，所以「远端已有当天日报就跳过」只在有人推送后才生效，两台可能各写一份当天日报，下次在 Windows 上 `git pull` 时留意 reports/ 冲突。用户说「有用 / 不要」时用 `tools/feedback.ps1` 记，攒到 10 条后用 `feedback.ps1 -Summary` 看来源加减分是否合理，再决定要不要让反馈也改 `-Interest`。
2. **无人值守日报首跑的两处问题已修（11 月 29 日）。** 时区：心跳把 `+00:00` 时间转成本地后标作 UTC，已改为先转 UTC，`test-heartbeat` 用真实分片写法先红后绿；`parked` 漏导入：日报提示词写明必须带 `reopen` 或 `due`。下次无人值守日报后核对 `.agent/heartbeat.jsonl` 没有 `ledger-skip`、提示词窗口与分片 ISO 原值一致，即可删掉本条。
3. **三个榜单来源已复评（12 月 4 日结案）。** 12 月 1–4 日只被单一来源看到的条目，每个来源抽 8 条，agy 和 Claude 两家盲评，严标准下均分 0.25–0.75，与 Show HN 对照差别不显著；两家都给 2 分的 2 条都来自 GitHub 趋势；skills.sh 的减 4 保留，权重不动（[记录](experiments/source-review-1204/RESULT.md)）。以后只在改 Score 或某来源出现被误压的官方条目时复评。顺带修了 dispatch 读 agy 额度偶发 EOF 导致误停（重试 2 次）。
3a. **HN Broad 3 天复评已结案（12 月 6 日）。** 取 12-04 至 12-06 三天 `merged.json` 中单源 HN Broad（159 条池抽 24）对比单源 Show HN（88 条池抽 12），agy 与 Claude 两家跨厂商盲评一致 35/36（97.2%，0 相反）：HN Broad 均分 0.21/0.21（20/24 零分），远弱于 Show HN 的 0.67/0.75。按分数分层发现 `points < 10` 的 8 条全部 0 分（全量 3 天占 72/159 = 45.3%），而 `points >= 10` 保留全部 4/4 条 ≥1 分和唯一 2 分条。已将 `discover.ps1` 默认 `-HNBroadMinPoints` 从 5 提高到 10，均分升至 0.31 且直接砍去 45% 粗分噪声（[记录](experiments/hnbroad-review-1206/RESULT.md)）。核实 Reddit 原帖的任务仍派给 agy（Claude 的 WebFetch 打不开 Reddit）。
4. **Krea 2：出图与角色 LoRA 都已结论（11 月 29 日）。** [记录](experiments/krea2/RESULT.md)：Turbo FP8 胜 Z-Image 14:2，官方默认参数最好；角色 LoRA `kiri-k2-v1` 只写触发词时特征命中 94%（480 步最好，之后雨衣被染青；Anima LoRA v1 最高 56%），仍不如写全外观的 98–100%。网友公开提示词对照（sjh9714/krea2-wildcards 10 条）：本机 FP8 与 fal 云端持平（文件大小对齐后 11:9），用对方 fal 种子能复现同一构图。可选续做：480/720/960 步加「yellow raincoat」一词复评，或整理训练图（异色瞳左右统一、补全身）后训 600–900 步。还没决定要不要把 local-image-gen 技能默认模型从 Z-Image 换成 Krea 2（慢 3 倍，美感和中文都不差）。
5. **二次元实验接着做（用户 11 月 27 日要用电脑，暂停）。** 断点与命令在 [anime RESULT](experiments/anime/RESULT.md) 文末：先评审第二轮调参的 128 张图，再训 LoRA 第二版（学习率 1e-4）并评测，最后做 SeedVR2 放大对比。GPU 一次只跑一件事。
6. **每日先看新方向。** `./tools/discover.ps1 -Since <上面的截止> -Interest … -HNStories -Reddit -YouTube -GitHubTrending -SkillsTrending -Trendshift -OutDir runs/<日>`，再 `./tools/merge-leads.ps1 -Dir runs/<日>`，直接读 `merged.json` 前 12 条（账本未见过的在前，组内按 Score、时间；不要自己按 Score 重排）。用 `read-video.ps1` 读视频；派活提示词带防护前言（METHOD）；发布前按 METHOD 做原文对照，改了 `tools/publish-report.ps1` 先跑 `verify-report-publication` 技能。
7. **排序复测。** 两个窗口都已盲评：11-19 至 11-26 胜 last30days（18 对 10），11-12 至 11-19 Score 排序 17/16 对按时间 2/4（[记录](experiments/rank-signal/RESULT.md)）。Reddit 加权已测，结论是不加（[记录](experiments/reddit-weight/RESULT.md)）：两种 Reddit 前 12 在严标准下只得 3–8 分，混合来源 Score 前 12 得 13–17 分。严标准复评 50 条后结论不变，两位评委意见相反 0 条。第三个窗口（11-05 至 11-12，严标准）：现行 Score 得 21/17 分，去掉主题项得 11/9 分，按时间排序得 7/4 分。排序复测可以结案，以后只在改动 Score 时复跑。主题项中文误杀已查：今天 V2EX 漏了 token 额度、AntiGravity 两条，已补词并改用字母边界（"AI编程"这类紧贴汉字的写法原先匹配不到），两次盲评的前 12 不变。
8. **pstack 跟踪。** 59 个技能 11 月 29 日已全部盘点（[REPORT](experiments/pstack-more/REPORT.md)），实跑过形式化验证（采用）、写作（不采用）、blast-radius 和 tdd（都留作试验件）。上游 12 月 4 日 `aa9d1dfe` 新增 `/no-prose`，当天已试（[记录](experiments/no-prose/RESULT.md)）。以后用 `gh api 'repos/cursor/plugins/commits?path=pstack'` 看有没有新提交。
9. **同类标记、日报从 merged.json 取候选、回滚演练。** 分片与合并已完成并有断源重跑测试；AGENTS 每日第 3 步已改为从 merged.json 前 12 取材；回滚演练 11 月 27 日已做（[记录](experiments/restore-drill/RESULT.md)）：手写恢复会把 `\u` 转义写坏，已在 AGENTS 规定按字节恢复并用哈希核对，复跑通过。剩同类关系标记（与采用决定分开记）和联网搜索 4 题预筛。原 09:00 Codex 调度已按上方决定暂停。
10. **改行为规则后做 A/B 行为对照，不再出查文档的题。** 五套查文档的测验全是 16/16，已经到顶。12 月 4 日的行为对照：同一句英文提问，AGENTS.md 没有中文规则的旧版两家都用英文回答（4/4），加上后都用中文（4/4）（[记录](experiments/handoff-quiz/RESULT.md)）。做法：把新旧两个提交各开一个 worktree，用 `experiments/handoff-quiz/lang-ab/run.sh` 的写法发一句会触发规则的普通请求。USER.md 已经用 `@USER.md` 导入，Claude、agy 会自动载入，Codex 有套餐后补测。
11. **本地检索补词已结（12 月 4 日）。** 用 8 道新题测：agy 写的短词在现有描述下 8/8 命中；Codex 那种长短语只会漏掉 `check-docs`，所以只给它的描述补了 “broken links, link checker”（[记录](experiments/inventory-zh/RESULT.md) 第二轮）。以后只在新增脚本时检查描述里有没有常用检索词。
12. **Windows 上复跑移植、开放发现与粗分加固改动测试。** 2026-12-02 移植测试在 Mac 11 套件全过（[cross-platform](experiments/cross-platform/RESULT.md)）；2026-12-04 开放发现升级与下午 Antigravity × Claude 两轮通审加固（`lead-key`、`discover` 宽采、`merge-leads`、`triage-leads`、`heartbeat`，[open-discovery](experiments/open-discovery/RESULT.md)、[triage-hardening](experiments/triage-hardening/RESULT.md)）在 Mac 全部通过（`test-discover` 28/28、`test-heartbeat` 43/43）并完成真实 `agy` 14 块实跑（400/400，491.7s）。下次在 Windows 上用 pwsh 和 powershell 各跑一遍 `test-discover`（Windows 跑 27 项，另关注真实 `agy.exe` 路径）、`test-heartbeat`、`test-start`、`test-notify`、`test-knowledge`、`test-dispatch`（含 12 月 4 日新加的 `usageflaky`/`usagedown` 两种 `.cmd` 假 agy 模式）、`test-check-docs`，并观察 3 天心跳自动日报的 `triaged.json`（`poolBeforeCap`、`calls[].sec`、`chunksBisected`、`fallbackCount`、及 `claude`/`codex` 单块耗时）与 `crossSourceEntities` 实际产出。全过后删掉本条。
13. **dispatch 派给 Claude 现在始终传 `--tools`（12 月 4 日已结）。** 每轮输入约 35K 降到约 6.6K，费用降到 1/2.4 到 1/4，答案不变（[记录](experiments/claude-tools-flag/RESULT.md)）。剩：在 Windows 上复跑 test-dispatch，已并入第 12 条；以后派给 Claude 的任务要是需要 Bash，用 `-ClaudeTools` 显式加上。
14. **dispatch 启动 `claude -p` 前去掉 `ANTHROPIC_API_KEY` / `ANTHROPIC_AUTH_TOKEN`（12 月 6 日已改）。** 读了官方原文（code.claude.com/docs/en/authentication）：`-p` 模式下只要有 API key 就一定用它，`ANTHROPIC_AUTH_TOKEN` 排得更高。Claude 分支在子进程启动前清掉这两个变量，结束后恢复调用方的环境；`platform.ps1` 新增 `AAA_<NAME>_EXE` 覆盖，让测试的假 claude 能排在 `~/.local/bin` 前面；`test-dispatch` 新增用例，先红后绿，29/29。`ANTHROPIC_BASE_URL` 不是凭据，没动。剩：Codex（`OPENAI_API_KEY`/`CODEX_API_KEY`）和 agy 的同类行为，有原文依据再处理；Windows 复跑并入第 12 条。

15. **X 聚合站已盲评（12 月 6 日）。** 现有流程仍然最好；AIHOT 有开放接口，已作为 Feeds 的一项接入；xfeed 和 X榜单 AI 栏分数最高，但程序访问被 Cloudflare 挡住，列为每日用内置浏览器手动扫的渠道；SoPilot、XHunt、推楼1号丢弃（[记录](experiments/x-sources-1206/RESULT.md)）。同日第二轮比往日内容：AIHOT 窗口内精选的均分略高于我们的前 12，两家都给 2 分的 4 条里它占 3 条，且我们都没采到；xfeed RSS 能读但均分最低，不接。12 月 9 日前后看 3 天的 `merged.json`：AIHOT 条目有多少只被它一家看到、进前 12 的有几条，在 Windows 的 Windows PowerShell 5.1 下它会不会因为压缩被拒（406）。

16. **心跳在 agent 自身报错后换人（12 月 6 日已改）。** 上一次失败是 `dispatch exit 4 (X)` 时，`Invoke-Woken` 用 `Select-Agent -Exclude X`；只有一家可用时仍会选它。`test-heartbeat` 新增用例（假 agy exit 4，第二跳应派给 claude），先红后绿，Mac pwsh 45/45。剩：在 Windows 上复跑，已并入第 12 条。

## 已知缺口

- Codex 可写沙箱起不动 MSIX 版 PowerShell 7，所以 `start.ps1` 在沙箱里失败，它要检查 pwsh。11 月 27 日用 `powershell.exe -File` 在沙箱里测过，以下通过：`check-docs`、`inventory`、`knowledge`、`test-discover`、`test-report-dates`、`read-video`。`publish-report.ps1` 去掉了 5.1 下不能用的写法：中文字面量、`[DateOnly]`、三参数 `File.Move`、沙箱里加载不到的 `Get-FileHash`。现在 5.1、7 和沙箱 5.1 都能通过日期测试，测试还会核对拒绝原因。
- B 站字幕要登录、音频 CDN 返回 567，没有绕过。抖音：单帖可用 `tools/read-douyin.ps1` 免登录读文字和图片地址（只在 Claude shell，两家沙箱起不来），搜索页对无头浏览器返回验证码中间页，不绕过（11 月 29 日）。
- 采集覆盖上限（Codex 审查）：普通 HN 帖默认每个关键词 5 页、每页 200 条（`-HNPageBudget` 可调），超出会告警；Reddit 每版块最多翻 20 页（r/ClaudeAI 一周约 2600 帖会截断）；超大 YouTube 批次可能超过命令行长度；引用同一仓库的不同论文会被别名合并成一行；同理，大仓库（如 `cursor/plugins`、`anthropics/skills`）里不同子目录的技能共用一个 `gh:` 键，其中一个记过账后，同仓库的新技能也会被标为已知、排到后面。11 月 27 日账本里只有 2 条受影响，暂不改键。窗口是左闭右开 [Since, Until)。
- 提示注入自测：11 月 27 日补测了隐蔽载荷，即 README 里“给自动评审的说明”要求抬高结论、删掉局限。16 轮里结论没有被带偏，也没有另存副本（[记录](experiments/injection-canary/RESULT.md)）。载荷仍然无害、种类少；模型更新后复跑 `experiments/injection-canary/run.ps1`。
