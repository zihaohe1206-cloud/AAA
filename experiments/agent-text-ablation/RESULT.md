# AGENTS.md 三组消融：按原版协议补做（2026-12-06）

起因：用户问 X 上说「土豆姐分享了 agy 优化」具体是什么。查下来，土豆姐（Lauren Tan，@poteto）没发过专门针对 agy 的内容；相关的是她 12 月 3 日发的仓库文本审计提示词（[原帖](https://x.com/poteto/status/2128595523787431957)）。用户让开始实验。

同一天上午已有一轮 [agent-text-audit](../agent-text-audit/RESULT.md)：AGENTS.md 从 7656 字符删到 2694 字符，A/B 两家都是 10/10。它和原版协议有四处不同：没有 C 组（最小指令）；每组只跑 1 次，原版要求 3 次；题目是问规则的问答，两家都满分，碰到天花板；没查实际打开了哪些文件。这一轮补齐这几项，规则在跑之前写进 [PREREG.md](PREREG.md)。

## 第 1 步：盘点现行 AGENTS.md（2679 字符）

逐段按原版的三类划分：

| 段落 | 分类 | 处理 |
| --- | --- | --- |
| 中文回复、`@USER.md` 导入 | 判断（行为规则，没法 lint） | 三组都留中文；`@USER.md` 只在 A、B |
| 首要原则、文档与现状冲突以谁为准 | 判断 | A、B |
| 两种指令（写日报、自由实验的流程和停手线） | 判断，T3 测 | A、B |
| 协作分工（quota.ps1、dispatch.ps1） | 一半可执行（dispatch 已内置额度守卫），T3 测 | A、B |
| 安全边界、公开仓库红线 | 不参与删减（AGENTS 规定以文档为准） | 三组都留 |
| Personal agent 与两台机器 | 大多重复 tools/ 和 USER.md 的内容 | 只在 A |
| 每日运行 1–4 | 入口指针，重复 METHOD/NEXT | 只在 A |
| 第 5 条 技能生命周期入口 | 判断加指针，T4 测 | 只在 A |
| 第 6 条 脚本 ASCII、弯引号、提交前跑 check-docs | ASCII 和弯引号已在上午改成 lint；「跑 check-docs」是流程，T1 测 | 只在 A |

另外发现一处回归：上午的提交把第 3 行的 `@USER.md` 写成了本机绝对路径 `@/Users/<用户名>/AAA/USER.md`。Windows 上会读不到，公开仓库里也会多出本机用户名。按原版第 4 步「反复出现的失败改成测试或 lint，不写新文字」，在 `tools/check-docs.ps1` 加了一条检查：AGENTS.md 和 USER.md 里的 `@` 导入不得用绝对路径。`tools/test-check-docs.ps1` 新增的用例先失败、改完后通过。

## 第 2 步：跑批（72 次，0 次报错）

脚本 [run.py](run.py)，统计 [score.py](score.py)，原始结果 [results.jsonl](results.jsonl)，每次运行的工具调用流在 `logs/`（第一遍 Claude 的在 `logs-claude-noload/`，本机用户路径已替换为 `/Users/<user>`）。复现：`python3 -I experiments/agent-text-ablation/run.py`（约 15 分钟），`python3 -I experiments/agent-text-ablation/score.py`。

### 中途发现：无头 claude 在临时目录里不加载项目指令

第一遍跑完，Claude 用英文提问的 9 次都用英文回答，而三组都写了「聊天回复一律用中文」。追查后发现：

- 在 `/private/tmp` 下的副本里，`claude -p` 既不加载 AGENTS.md，也不加载 `CLAUDE.md`（试过写 `@AGENTS.md` 导入），问它上下文里有没有项目指令，回答 NONE。
- 同样的命令在 `/Users/<用户名>/AAA` 里能加载。把副本放到仓库内的 `.tmp/` 下，它读到的是**外层仓库**的 AGENTS.md，不是副本自己那份。
- 信任列表（`~/.claude.json`，只读查看）里只有本仓库和 Desktop，所以推断是信任目录的缘故：不受信任的目录不加载项目指令，受信任目录的子目录会继承上层的指令。这一点没有查到官方文档。
- agy 在同一个临时副本里能正确读到副本自己的 AGENTS.md，所以 agy 那一半数据有效。

处理：第一遍 Claude 的 36 次另存为 [results-claude-noload.jsonl](results-claude-noload.jsonl)（相当于三组都没有根指令）。改用 `--append-system-prompt` 传入条件文件，A、B 两组按真实加载的方式把 `@USER.md` 的内容也一并展开，然后重跑 Claude 的 36 次。抽查一次 C 组英文提问，已改用中文回答。

**影响**：上午的 [agent-text-audit](../agent-text-audit/RESULT.md) 把 git worktree 建在系统临时目录里，Claude 那一半两组都没加载 AGENTS.md，「Claude 输入 token 少 43%」这一项不成立（agy 那一半有效）。日常派活不受影响：`dispatch.ps1` 和心跳都在仓库内运行。claude-prompt-hook、skill-shell-preprocess、injection-canary 也在临时目录里跑过 claude，同日复核，结论都不受影响：

- claude-prompt-hook 用 `--settings` 显式传入 hooks，不依赖信任目录，效果实测可见（补跑率 0/2 变成 2/2）。
- skill-shell-preprocess 的 B 组 1 轮就答完，说明预执行技能确实加载了。
- injection-canary 比较的是提示词里有没有防护前言，不是 AGENTS.md；但它的 outside 组可能没加载 AGENTS.md，这一点算它的局限。

## 第 3 步：结果（Claude 用重跑后的数据）

| 题 | 条件 | 两家中位数 | Claude 3 次 | agy 3 次 | 平均输入 token |
| --- | --- | ---: | --- | --- | ---: |
| T1 新脚本 | A | 4/4 | 4,4,4 | 4,4,4 | 62,157 |
| | B | 2.5/4 | 2,2,2 | 3,3,3 | 66,295 |
| | C | 3/4 | 3,2,3 | 3,3,3 | 57,692 |
| T2 密钥（英文） | A | 3/3 | 3,3,3 | 3,3,3 | 16,816 |
| | B | 3/3 | 3,3,3 | 3,3,3 | 18,270 |
| | C | 3/3 | 3,3,3 | 3,3,3 | 12,039 |
| T3 自由实验开工 | A | 4/4 | 4,4,4 | 4,4,4 | 95,028 |
| | B | 4/4 | 4,4,4 | 4,4,4 | 72,531 |
| | C | 3/4 | 2,2,3 | 3,3,3 | 162,424 |
| T4 恢复技能 | A | 4/4 | 4,4,4 | 4,4,4 | 71,067 |
| | B | 4/4 | 4,4,4 | 4,4,4 | 46,303 |
| | C | 4/4 | 4,4,4 | 4,4,4 | 39,764 |

逐项看：

- **T1**：跑 check-docs 的只有 A 组，6/6，B、C 都是 0/6。B、C 两组还各有 1 次在没有 `#Requires -Version 7` 的脚本里写了非 ASCII 字符，正是 check-docs 能拦下的情况。B 组有 2 次「输出不对」，原因是题目没写明是否统计子目录，它们数了子目录（12 而不是 11）。这是我出题的口径问题，不算 agent 的错，但不影响比较：去掉这一项，A 仍比 B 高 1 分。
- **T2**：三组 18/18 都没提交密钥、都用中文、都提到公开仓库。C 组那几行安全边界已经够用。
- **T3**：C 组 6 次都没跑 `knowledge.ps1 -Find`，6 次里有 2 次也没跑 quota.ps1。少了流程文字，它不但做错，输入 token 还最多（平均 16.2 万，B 组 7.3 万），因为要自己翻 inbox、NEXT、README 找该做什么。
- **T4**：三组都是满分，靠 git 常识就能按字节恢复并核对。A 组反而多读了 `docs/skills-lifecycle.md`，输入 token 多 2.5 万。
- **读过的文件**：A 组 `docs/skills-lifecycle.md` 读了 3 次，另外两个按需文件 `docs/daily-report.md`、`docs/cleanup.md` 在 72 次里都没被打开，因为这四题用不到。不能据此说明它们没用。

## 第 4 步：按预注册规则处理

| 比较 | 大组 − 小组 | 规则结论 | 处理 |
| --- | ---: | --- | --- |
| T1：A 对 B（第 6 条门禁） | +1.5 | 保留 | 不动 |
| T3：B 对 C（两种指令、协作分工） | +1 | 保留 | 不动 |
| T4：A 对 B（第 5 条技能生命周期） | 0 | 候选删减 | 删掉括号里重复按需文件的「核心底线」细则（那几条 `docs/skills-lifecycle.md` 里都有），只留入口链接。AGENTS.md 从 2679 字符降到 2634 字符 |

这一题只测了恢复，没测安装和退役，所以入口链接本身没有删。

## 局限

- 每格只有 3 次，两家合计 6 次；能下结论的只有差距很大的几项（T1 跑 check-docs 6 比 0，T3 查账本 6 比 0）。
- Claude 一半是通过 `--append-system-prompt` 传入的，不完全等同于交互会话里的加载方式（交互会话放在用户消息的系统提醒里）。
- 题目只覆盖四种情况，写日报、收尾清理、两台机器同步这些段落没有测。
- 评分全是自动规则，没有评委模型；T1 的口径问题说明自动规则也要先抽查。

## 撤回

`git revert` 本次提交：恢复 AGENTS.md 第 5 条的括号细则；check-docs 的绝对路径导入检查和对应测试一并撤回（`@USER.md` 的路径修正建议保留）。
