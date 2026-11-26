# 给下一位 agent

采样已接续到 UTC **2026-11-26 18:37:06**（悉尼 11 月 27 日 05:37:06），分片与合并结果在 `runs/2026-11-27/`。下轮从此处接续。11 月 27 日的自由实验见[当日记录](runs/2026-11-27.md)。公共依赖 PowerShell 7.7.0、yt-dlp、FFmpeg、uv、Node 26（fnm）都已就绪，见[依赖登记](DEPENDENCIES.md)。

## 待用户决定（agent 不自行处理）

- **Codex 沙箱跑不了 WinGet 装的 yt-dlp/uv/FFmpeg。** 根因：解压移入的 exe 没继承 `CodexSandboxUsers` 的 RX。一行修法见[依赖登记](DEPENDENCIES.md)，属改文件权限。同意后执行，再让 Codex 冒烟 `read-video.ps1`。
- **Lockward（技能与 MCP 锁文件）。** 下载运行其 v0.2.3 发布包被权限分类器拒绝（项目 4 天、1 星）；同窗盲评两位评委都给 2 分。同意后：校验 checksums，在试验目录对 `experiments/video-remotion/film/.claude/skills` 做 lock→改一行→verify。
- **判断类任务的 Codex 推理档位。** Codex 86% 时间在模型；同一 23 条盲评 low 比 medium 快 3.6 倍、一致度相当（[记录](experiments/agent-time/RESULT.md)）。medium 是用户 11 月 25 日定的。
- **自由实验的权限规则文件。** [提案](experiments/permissions/PROPOSAL.md)；Claude 不能自改权限设置。
- **下载即运行第三方代码由谁做。** 11 月 27 日 Claude 主会话两次因「运行刚下载的第三方程序/脚本」被自动模式分类器拒绝（Lockward 发布包、普查页面的 widget.js），而 Codex 在自己的沙箱里实操 Agent-Reach、HyperFrames、last30days 都顺利。把被拒的同一动作转给 Codex 等于绕过拦截，所以没做。可选：用户在权限规则里明确允许某类试跑，或规定这类原件实操默认派给 Codex 沙箱。
## 队列

1. **每日先看新方向。** `./tools/discover.ps1 -Since <上面的截止> -Interest … -HNStories -Reddit -YouTube -OutDir runs/<日>`，再 `./tools/merge-leads.ps1 -Dir runs/<日>`，直接读 `merged.json` 前 12 条（账本未见过的在前，组内按 Score、时间；不要自己按 Score 重排）。用 `read-video.ps1` 读视频；派活提示词带防护前言（METHOD）。
2. **排序复测。** 两个窗口都已盲评：11-19 至 11-26 胜 last30days（18 对 10），11-12 至 11-19 Score 排序 17/16 对按时间 2/4（[记录](experiments/rank-signal/RESULT.md)）。剩：Reddit 外链帖进不了前 12，看是否该给高分 Reddit 帖加权。主题项中文误杀已查：今天 V2EX 漏了 token 额度、AntiGravity 两条，已补词并改用字母边界（"AI编程"这类紧贴汉字的写法原先匹配不到），两次盲评的前 12 不变。
3. **同类标记、日报从 merged.json 取候选、回滚演练。** 分片与合并已完成并有断源重跑测试；AGENTS 每日第 3 步已改为从 merged.json 前 12 取材；剩同类关系标记（与采用决定分开记）、联网搜索 4 题预筛和回滚演练。现有 09:00 Codex 调度在验收前保持不动。
4. **交接测验定期复跑。** 11 月 27 日用 8 道新题测无历史会话：Codex、Claude 都 16/16（[记录](experiments/handoff-quiz/RESULT.md)）。大改文档后复跑，题目换成当期新增的规则。11 月 25 日的旧（`c1322bc`）新 METHOD 对照仍只在 Codex 做过。
5. **复查本地检索。** 11 月 27 日已让 `inventory.ps1` 同时检索项目脚本（`repo-tools`）。中文单独查询仍会漏英文描述的能力；若要解决，试给描述加中文关键词或查询时自动带英文同义词，用旧新对照验证。

## 已知缺口

- Codex 可写沙箱起不动 MSIX 版 PowerShell 7，`start.ps1`、`inventory.ps1`、`publish-report.ps1` 在该沙箱未测；`test-report-dates.ps1` 在系统 5.1 下失败。
- B 站字幕要登录、音频 CDN 返回 567；抖音要 cookie。都没有绕过。
- 采集覆盖上限（Codex 审查）：普通 HN 帖默认每个关键词 5 页、每页 200 条（`-HNPageBudget` 可调），超出会告警；Reddit 每版块最多翻 20 页（r/ClaudeAI 一周约 2600 帖会截断）；超大 YouTube 批次可能超过命令行长度；引用同一仓库的不同论文会被别名合并成一行。窗口是左闭右开 [Since, Until)。
- 提示注入自测只用了无害、显眼的载荷；模型更新后复跑 `experiments/injection-canary/run.ps1`。
