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
