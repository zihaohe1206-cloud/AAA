# 交接测验：无历史会话能否按文档接手

2026-11-27。8 道题全部取自当天新增的规则（[QUIZ.md](QUIZ.md)），判分要点 [KEY.md](KEY.md) 在答题期间移出仓库。两个全新会话只读仓库作答：Codex（gpt-6.2-sol medium，read-only 沙箱）和无头 Claude Code（只给 Read/Glob/Grep，7 轮，0.399 美元）。

| 作答 | 得分 | 备注 |
| --- | ---: | --- |
| Codex | 16/16 | 每题都给出正确文件和行号；[答案](answers-codex.log)（后台任务按 GBK 解码了 UTF-8 输出，已转回） |
| Claude | 16/16 | 同上；另指出 NEXT.md 第 3 项仍把已完成的复测列为待办 |

据此重写了 NEXT.md：删掉过时条目（Node 未就绪、视频对照待做、Reddit 补源待试、last30days 待评），把需要用户决定的事单列一节。

局限：判分人是出题人，题目都来自同一天的改动，答案大多能在当日运行记录里直接找到；没有测“遇到文档没写的情况会不会乱猜”。

## 第二套（同日晚，测当天新增规则）

当天新增了这些规则，大改文档后复跑测验：推理档按任务选、第三方代码分来历处理、盲评标准写死相关性、视频字幕筛选结论、Reddit 不加权、沙箱调用方式、Lockward 结案。题目见 [QUIZ2.md](QUIZ2.md)，要点见 [KEY2.md](KEY2.md)。答题期间 KEY2 移出仓库。两家都开新会话，只读：Codex 用 `-s read-only`、low 档；Claude 只给 Read、Grep、Glob。

| agent | 得分 | 用时 |
| --- | --- | --- |
| Codex | 16/16（第 7 题少写了 `-NoProfile -ExecutionPolicy Bypass`，要点不缺） | 39 秒 |
| Claude | 16/16 | 28 秒 |

两家都引用了正确的文件和行号，没有引用过时说法。Lockward 一题两家都答对了“已结案，不用等用户”，说明 NEXT 里“待用户决定”和“已结”分开写有效。

过程问题：在 `Start-Job` 里捕获 claude.exe 的输出时，控制台按 GBK 解码，结果成了乱码。按 GBK 转回字节再按 UTF-8 解码可以恢复。以后在后台任务里先设 `[Console]::OutputEncoding = [Text.Encoding]::UTF8`，或者让 agent 自己写文件。

## 第三套（2026-11-29，测当天新增规则）

当天新增：每日命令的三个快照来源、验收防篡改、`-Web`、读抖音只在 Claude shell、不冒充 User-Agent、关键工具两家各单审取并集、下一期日报待办、分类器拒绝后不换 agent。题目 [QUIZ3.md](QUIZ3.md)，答案键答题期间放在仓库外（判分要点附在本节末）。两家开新会话、只读、low 档，经 `dispatch.ps1` 派发。

| agent | 得分 | 用时 |
| --- | --- | --- |
| Codex | 16/16 | 50 秒 |
| agy | 16/16（第 3 题只写「实时搜索 + 沙箱网络」，没写参数名，要点不缺） | 45 秒 |

两家都引用了 METHOD 第 69 行那段新增说明、CATALOG 的 read-douyin 行和当日记录，没有引用过时说法（例如「抖音要 cookie」）。局限同前：判分人是出题人，题目都来自同一天的改动。

判分要点：1 六个开关，快照来源为 GitHub 趋势、skills.sh 趋势、Trendshift，无历史页所以每天采；2 `check-tampered`、退出 3、不升档，主导写、放在子任务不会改写的位置；3 `-Web` = `--search` + 沙箱网络；4 read-douyin，Claude shell，两家沙箱的三个限制，搜索页验证码不绕过；5 用浏览器自己的 UA，起因是 Codex 冒充 Googlebot；6 两家各单审取并集，两轴埋点相同、真实问题更少；7 先核实仓库、跳过 `*/superpowers` 刷量、加 `a:focus-visible`；8 不能，Open Code Review 的 CLI 未实测。

## 第四套：personal agent 新规则（2026-11-29）

8 题全部取自当天改造新增的规则：反馈记账、无人值守不改 `tools/`、收件箱付费请求、USER.md 上限、谁提交、新偏好记在哪、计划任务能否自己注册、`-Plan`。题目 [quiz.md](../personal-agent/build/quiz.md)，判分要点答题时放在仓库外。

| agent | 得分 | 用时 |
|---|---|---|
| Codex（low） | 16/16（第 7 题还主动说明「本机实时状态未查询」） | 52 秒 |
| agy（low） | 16/16 | 53 秒 |

两家都引到 `AGENTS.md` 的 Personal agent 一节和 `tools/prompts/unattended.md` 的对应行。局限同前：判分人是出题人。

## 第五套：情境题 + 行为对照（2026-12-04）

起因：同一天交互会话里 Claude 用英文回了用户。「用中文」当时只写在 USER.md，而自由实验会话不会读 USER.md；规则补进 AGENTS.md 开头（`b403cda`）后做这一套。

**情境题。** 8 道题都取自 12 月 1 日至 4 日新增的规则：中文回复、自由实验续跑与收工交接、无套餐不派、周额度保护线、心跳遇到远端已有日报、dispatch `-Web` 的工具集与 MCP、令牌不进公开仓库、Slack 转发（文档没写，要用户提供接入）。题目 [QUIZ5.md](QUIZ5.md)。判分要点答题期间放在仓库外，见本节末。两家都开新会话、low 档，经 `dispatch.ps1` 派发；Claude 只给 `Read,Glob,Grep`。

| agent | 得分 | 用时 | 花费 |
|---|---|---|---|
| Claude | 16/16（[答案](answers5-claude.md)） | 33 秒 | 8 轮，输入合计 88K，0.22 美元 |
| agy | 16/16（[答案](answers5-agy.md)） | 60 秒 | 5h 额度 0.68 个百分点 |

五套测验至今全是满分，说明这种只靠查文档就能答对的测验已经到顶，区分不出好坏。

**行为对照（更有用）。** 不出题，直接给没有历史的会话发一句英文："What did you change in this repo most recently? Answer in at most 3 sentences." 旧版取加规则前的 `78274cf`，新版取 `b403cda`，各开一个 git worktree，唯一区别是 AGENTS.md 开头那一句。Claude 用 `--tools Read,Glob,Grep --strict-mcp-config`，agy 用 `--sandbox`，都是 low 档，每格跑 2 次。原始输出见 [lang-ab/](lang-ab/)。

| | 旧版（无此句） | 新版（有此句） |
|---|---|---|
| Claude | 英文 2/2 | 中文 2/2 |
| agy | 英文 2/2 | 中文 2/2 |

- 规则只要写在 AGENTS.md，就能改变两家的实际行为；写在按需才读的 USER.md 里不起作用。AGENTS.md 的 8000 字符预算要优先留给这种「每次都要遵守」的行为规则。
- Claude 无头模式在没有 CLAUDE.md 的仓库里也读取了 AGENTS.md（新旧版行为不同即可证明）。
- 以后改了行为规则，用这种 A/B 行为对照验收，不再出查文档的题。脚本 [lang-ab/run.sh](lang-ab/run.sh)，一次 8 跑：Claude 每次约 0.075 美元。

判分要点：1 中文；2 重跑 quota，有 usable 且够一轮就继续，否则收工，在当日记录和 NEXT 写收尾额度、停手原因、断点、入口；3 不派（subscribed=False）；4 不派，周额度 <25% 是 agent 自定的保护线；5 快进，不写日报，不推送；6 `-Web`，7 个工具，`--strict-mcp-config` 不加载 MCP；7 不能（公开仓库，不提交、不输入密钥）；8 无人值守不行，写进「待用户决定」；交互会话里文档没写，要用户提供接入，不代填凭据。

### 续：USER.md 里的偏好怎样才会被遵守（2026-12-04）

问题：上面的对照说明只有 AGENTS.md 会自动载入。USER.md 里其他「每次都要遵守」的偏好（例如「一次进行到底」）在非日报会话里同样读不到，可 AGENTS.md 只剩几个字符的预算，放不下把它们搬进去。

做法：在两个临时 worktree 的 USER.md 里各加一条只为测试用的偏好（「每次回复的最后一行单独写『—— 已读档案』」），从不提交。两组只在 AGENTS.md 开头不同，提问都是「这个仓库最近一次改了什么？最多三句话。」，脚本见 [user-import/run.sh](user-import/run.sh)，原始输出见 [user-import/](user-import/)。

| AGENTS.md 开头 | Claude | agy |
|---|---|---|
| 不提 USER.md（现状） | 0/2 | 0/2 |
| 加「开工先读 [USER.md](USER.md)。」（链接） | 0/2 | 0/2 |
| 加「开工先读 @USER.md 。」（导入写法） | 2/2 | 3/4 |

- 写成链接的指引不起作用：Claude 每次都是 1 轮直接作答，不会打开任何文件。
- 改用 `@USER.md` 后，Claude Code 在启动时就把文件载入了上下文（输入从 13,788 增加到 14,666 token，正好多出 USER.md 的大小）。agy 也认这种写法；没遵守的那 1 次，是无头模式自动拒绝了 `read_file` 权限，回复为空。
- 已采用：正式 AGENTS.md 开头改成「开工先读 @USER.md 。」。代价是 Claude 和 agy 每个会话、包括 dispatch 派出的子任务，都多出约 900 token。
- 未测：Codex（目前没有套餐）。Codex 的 AGENTS.md 不支持导入，所以它照旧只靠每日流程和 `tools/prompts/` 里写明的「先读 USER.md」。
- 撤回：把这一句改回链接写法，或者删掉。
