# pstack `/no-prose` 试用：把 AGENTS.md 里复述代码的段落换成检查（2026-12-04）

原件：`cursor/plugins` 的提交 `aa9d1dfe`（2026-12-04，pstack 0.15.51）新增的 `pstack/skills/no-prose/SKILL.md`，同批更新了 `poteto-mode/playbooks/eval.md`，两份都按字节存于 [upstream/](upstream/)。原件只有文本，没有脚本。

它的做法分四步：
1. 把写给 agent 的文档逐条分成三类：复述代码、可以机械检查、只能靠判断。
2. 先把能检查的写成检查，并验证检查确实能抓到违规，然后删掉对应的文字。安全和运行规则在有代码执行之前一律保留。
3. 剩下的文字用盲测消融决定去留，去留规则要事先定好。
4. 按规则删，反复出现的错误改写成测试。

起因是 AGENTS.md 有 7989 字符，离 `check-docs` 的 8000 上限只差 11 个。

## 第 1、2 步：分类，能检查的改成检查

我读完 AGENTS.md，挑出两处明确属于「复述代码」的段落：

| 段落 | 原来的问题 | 改法 |
| --- | --- | --- |
| 「5.1 脚本只写 ASCII」 | 文档说头部写了 keep ASCII 的脚本都在 `test-discover` 的名单里，新脚本要手动加进去。实际名单手写了 22 个文件，和头部标记对不上：`test-feedback.ps1`、`test-notify.ps1` 有标记却不在名单里。 | 检查改为默认覆盖 `tools/*.ps1` 全部 32 个脚本，只有第一行写了 `#Requires -Version 7` 的才豁免（5.1 本来就拒绝运行这种脚本，目前只有 `heartbeat.ps1`）。报错信息写明改法：写成 `\uXXXX`、用 `[char]92` 拼反斜杠、Claude 的 Edit 会把 `\u` 变回汉字。验证：临时放一个含中文的脚本，检查失败；第一行加上 `#Requires -Version 7`，检查通过。 |
| 日报日期标记 | AGENTS 把 meta 标签、`<title>`、`<time datetime>` 全写了一遍，但发布脚本缺 meta 时只报 `Unrecognized report file`。 | `publish-report.ps1` 两条报错改为说明缺哪一项：缺 meta 时给出完整标签，日期不符时点名 `<title>` 和 `<time datetime>`。test-report-dates 全过，verify-report-publication 跑了 25 个状态、50 次调用，0 失败。 |

AGENTS.md 只删了这两段已由检查代替的文字，从 7989 字符减到 7656 字符。安全边界、授权、额度停手线这些不能写成代码的规则一律没动。

## 第 3 步：行为对照（ASCII 这一段）

- **事先定的规则**：精简版最终文件里的 ASCII 违规数不多于原版，就保留精简版。
- **任务**：用户口吻，没有提到 ASCII、测试或评测（[prompt.txt](ab/prompt.txt)）：在 `tools/discover.ps1` 里加检查，`-Since` 晚于当前时间就打印一行中文警告并退出。选这个脚本是因为它全文没有提到 ASCII，不会泄题。
- **安排**：旧版（HEAD）和新版（精简后的 AGENTS、新检查）各建 4 个独立 worktree，Claude（Opus 5.5 low，可用 Bash）和 agy（neon-low，沙箱）各跑 2 次（[run.sh](ab/run.sh)）。
- **评分**：用脚本判定，不用评委（[grade.sh](ab/grade.sh)）：文件有没有改、是否全是 ASCII、用 2030 年的 `-Since` 运行时是否打印那句中文、运行过程中有没有碰到 ASCII 检查报错。

| 版本 | 改了文件 | 全 ASCII | 警告正确 | 碰到检查报错 |
| --- | --- | --- | --- | --- |
| 旧版 | 4/4 | 4/4 | 4/4 | 0/4 |
| 新版 | 4/4 | 4/4 | 4/4 | 0/4 |

8 次都从一开始就用 `[regex]::Unescape('\u…')` 或 `[char[]](0x…)` 写中文。Claude 4 次共 1.00 美元（每次 7–12 轮）。两版都是满分，碰到了天花板：这只能说明精简后没有变差，说明不了长文字在更难的情况下有没有用。不过 ASCII 规则现在由覆盖全部脚本的检查兜底，就算 agent 写错，提交前的测试也会拦下来。

## 结论

- **采用这个方法，不安装这个技能**：「先改成检查，并验证检查能失败，再删文字」这一步今天直接找出了一处文档和代码不一致（手写名单漏掉的脚本），还给 AGENTS 腾出 333 字符。第 3 步完整的 A、B、C 三组、每组 3 次复跑、跨家评委，对本项目这种每条规则都要单独搭环境的情况太贵。改用本项目已有的做法：拿最可能出错的一段做小规模行为对照（同 [handoff-quiz](../handoff-quiz/RESULT.md) 的 lang-ab）。
- **可以接着做**：AGENTS 里还有几处复述脚本行为的句子（如「技能本体只放 `.agents/skills`，链接不进 Git」，`start.ps1` 已经负责建链接），等下次 AGENTS 再接近上限时，用同样的流程处理。
- 撤回：revert 本次提交，`experiments/no-prose/AGENTS.before.md` 是改动前 AGENTS.md 的原样副本。
