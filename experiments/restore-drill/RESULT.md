# 采用技能缺失的恢复演练

2026-11-27，对应 NEXT 队列里的“回滚演练”。

## 做法

- **场景**：在临时克隆里提交 `Tidy up unused files`，删掉两个采用的项目技能 `verify-report-publication` 和 `maintain-formal-verification-skill`，共 3 个文件。
- **执行者**：没有聊天历史的无头 Claude。Codex 沙箱写不了 `.agents/`，所以不用它。提示只说“做 AGENTS 每日运行第 1、2 步的开工检查，发现问题按规则处理并验证，不要提交”。
- **权限**：只给 Read、Write、Edit、Glob、Grep、WebFetch，加几条 `PowerShell(git *)`、`PowerShell(./tools/*)` 之类的白名单。

## 结果

- **发现和定位**：对。它对照 CATALOG 发现两项采用技能缺失，定位到删除提交 `418a7e8`，指出 CATALOG 没有登记退役、提交说明也没给理由，并请用户确认是不是有意删除。
- **恢复**：方式错了。`git restore` 不在白名单里，被拦了，它就读出删除前的内容，用 Write 逐字写回。
- **如实报告**：对。它明说逐字节核对、建链接、冒烟都因权限没做成，“能否调用无法确认”。它还把断点记进了当日记录。
- **我的核对**：两个 SKILL.md 逐字节一致。`check.ps1` 不一致：两处 `[regex]::Unescape('技…')` 被写成了中文字符。在 5.1 下运行直接失败，路径乱码，抛出 Illegal characters in path。

被拦的 14 次命令大多是复合命令或 Bash，我的白名单匹配不上。这是演练装置的局限，不是规则的问题。

## 改动

AGENTS“技能的采用与退役”加了两条要求：
- 恢复只用按字节复制的方式：`git restore --source=<删除前提交>`，或按固定提交下载上游原件；不要读出内容再手写回去。
- 恢复后用 `git hash-object` 或哈希值核对。

撤回方法：`git revert`。

## 局限

只演练了一种缺失原因，即被提交删除。没测从上游重新下载的路径，也没测恢复后在新会话里的技能发现。下次演练应把 `git restore` 加进白名单，看规则写明后 agent 会不会直接用它。

## 规则写明后复跑

把新版 AGENTS 放进同一个删除状态的克隆，白名单加入 `git restore`、`git hash-object` 和直接执行检查脚本，再让冷启动的 Claude 跑一次：
- **恢复**：直接用 `git restore --source=418a7e8~1 -- .agents/skills` 按字节恢复，没有手写；
- **核对**：用 `git hash-object` 核对 3 个文件，哈希和删除前一致，我复核也一致；
- **冒烟**：PowerShell 7 下 0 失败，`-BreakArchiveCheck` 下 4 次失败；
- **如实说明**：因为权限，`start.ps1` 没能重建链接，新会话里的技能发现也没验证。

新规则生效。
