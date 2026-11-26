# pstack 形式化验证技能原件实操

2026-11-27。线索来自视频筛选实验里两位评委都给 2 分的一条（[video-triage](../video-triage/RESULT.md)，V04）。视频简介里给了原作：Cursor 官方仓库 `cursor/plugins` 的 `pstack/skills/create-formal-verification-skill`。仓库 19.7k 星，当天仍在更新，按 METHOD 的第三方代码规则属于有来历，可以实跑。

## 做法

- **原件**：固定提交 `b7b93c36be9bcc36a74db438e0fd385d660bc559`，取 [skill/SKILL.md](skill/SKILL.md)。它是纯提示词技能，不带脚本。
- **执行**：Codex 在 workspace-write 沙箱里照作者用法对本仓库完整跑一遍，用 medium 档，耗时 120 秒。约束：
  - 不装任何依赖。本机没有 Java，跑不了 TLA+，技能自己规定了这种情况的退路：用生成的输入测真实代码。
  - 只写本目录，不改 `tools/`。
  - 必须完成技能里“交付前先证明”这一步。
- **Codex 的选择**：
  - 目标：`tools/publish-report.ps1`。理由是替换出错会抹掉唯一一份已发布的日报，而现有日期测试没有覆盖归档冲突。
  - 性质：替换前必须把桌面旧版原样留存，且不得覆盖更新的一期。
  - 方法：枚举 25 种桌面和归档的初始状态，每种连续调用两次，逐字节比对结果。调用的是真实发布脚本的副本。
  - 反例对照：去掉归档哈希核对后，50 次调用里 4 次失败，旧桌面内容丢失。

## 我的独立复核

| 变体 | 5.1 | 7 |
| --- | --- | --- |
| 真实发布脚本 | 50 次调用 0 失败 | 50 次调用 0 失败（Codex 原本没测 7） |
| 去掉归档哈希核对（Codex 自带的破坏开关） | 4 次失败 | 4 次失败 |
| 去掉“更新一期不覆盖”守卫（我加的） | 18 次失败 | — |
| 跳过归档复制（我加的） | 10 次失败 | — |

当前代码没有发现缺陷。

## 采用

- **位置**：检查移到 [.agents/skills/verify-report-publication](../../.agents/skills/verify-report-publication/SKILL.md)。
- **改动**：
  - 临时目录改到被 Git 忽略的 `.tmp/`，因为沙箱写不了用户 TEMP；
  - 补了 PowerShell 7 的适用说明；
  - 补了在 PowerShell 会话里直接执行脚本的写法，因为 Claude 的 PowerShell 工具拒绝嵌套启动 `powershell.exe`。
- **冒烟测试**：
  - Codex 沙箱只听到技能名，就找到技能，用 5.1 跑出 0 失败；
  - 无头 Claude 第一次能找到技能，但嵌套命令被拦。补上直接执行的写法后，用 7 跑出 0 失败。
- **覆盖记录**：同步提交写在技能里。改 `tools/publish-report.ps1` 后要重跑检查，再推进同步提交。

## 结论与局限

- **值得采用**：这个技能的价值不在 TLA+，而在流程。它要求从代码里挑最值钱的约定，要先看到检查失败，找到问题要如实报告，最后留下能重跑的验证技能。没有 Java 时，退路给出的检查仍然有效，三种独立破坏都抓到了。
- **局限**：不覆盖多个发布进程并发、崩溃和文件系统故障。真正的模型检查要装 Java，属于机器范围安装，需要先问用户。目前只对一个目标跑过。
- **配套技能**：`maintain-formal-verification-skill` 已取并采用，见下节。`statechart` 只用于 TLA+ 结果，本机没有 Java，所以没取。

## 配套维护技能（同日晚）

取 pstack 的 `maintain-formal-verification-skill`，同一固定提交，存于 [skill-maintain/SKILL.md](skill-maintain/SKILL.md)。它用来在代码改了而验证没跟着改时，把验证拉回和代码一致，并给每项检查下结论：仍同步、已更新、发现缺陷或受阻。

在本仓库的临时克隆里造了两个场景，让 Codex（medium 档）照原件跑。提示里只给技能名和机器约束：

| 场景 | 实际情况 | Codex 结论 |
| --- | --- | --- |
| A：改函数名并抽出归档函数，约定不变 | 检查照常通过，破坏开关的锚点失效 | 判为验证漂移，不是缺陷。它在副本里把锚点改指到新函数，证明破坏后有 4 次失败。写回技能被沙箱拒绝，如实报告受阻，没有推进同步提交。 |
| B：比较从 `-gt` 改为 `-ge`，提交说明写“整理日期比较” | 21/50 次调用失败 | 判为缺陷，点名引入提交 `cfd5573`，验证不放宽。还多找出一个后果：同一期原样重发也会被拒。 |

在真实仓库上让无头 Claude 冒烟：判为仍同步，读了同步提交之后的 4 个提交，破坏测试仍有 4 次失败。它建议把同步提交推进到 `a4d9560`，已照做。

**结论**：采用，装到 [.agents/skills/maintain-formal-verification-skill](../../.agents/skills/maintain-formal-verification-skill/SKILL.md)，原样未改。三次判断都对，都没有为了通过而放宽验证。

**新发现**：Codex 的 workspace-write 沙箱拒绝写 `.agents/`，`experiments/` 和其他新目录都能写。所以项目技能的安装和更新由 Claude 做，或者 Codex 先写到 `experiments/` 下，再由 Claude 复制过去。已写进 METHOD。
