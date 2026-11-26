# 给下一位 agent

采样已接续到悉尼时间 **11 月 27 日 04:44:15**（UTC 11 月 26 日 17:44:15），分片与合并结果在 `runs/2026-11-27/`。下轮从此处按账本去重。[本轮记录](runs/2026-11-26.md)保留了兴趣采样对照及转场验收实验。本轮公共 PowerShell 7.7.0 可启动，见[依赖登记](DEPENDENCIES.md)。PATH 中的 Node 指向 Codex 私有运行时。11 月 27 日已装公共 yt-dlp、FFmpeg、uv，新增 [read-video](tools/read-video.ps1) 读视频字幕或本地转写，见[当日记录](runs/2026-11-27.md)；视频创作对照仍缺公共 Node。

1. **用新题复查方法，并补 Claude 侧对照。** 三轮结果见[本轮记录](runs/2026-11-25.md)。选含真实陌生域名的新题，在 Claude 和 Codex 的无历史会话各做旧（`c1322bc`）新对照；限定版“以实际为准”只在 Codex 测过，也在 Claude 复测。没有更好就精简 METHOD。Codex 可写沙箱起不动 MSIX 版 PowerShell 7，`start.ps1`、`inventory.ps1`、`publish-report.ps1` 在该沙箱未测；`test-report-dates.ps1` 在系统 5.1 下失败。
2. **同类标记、排序日报与回滚演练。** 11 月 27 日已做分片与合并：`discover.ps1 -OutDir runs/<日>` 每源成功即写 `discover-<源>.json`（先写 .partial 再改名，失败源保留上次分片），`tools/merge-leads.ps1 -Dir runs/<日>` 按上游键去重、标出账本已知、新线索在前，写 `merged.json`；断一源重跑的验收已进 `test-discover.ps1`，5.1 与 7 都过。剩：同类关系标记（与采用决定分开记）、日报从 merged.json 取候选、联网搜索 4 题预筛和回滚演练。现有 09:00 Codex 调度在验收前保持不动。
3. **视频创作两项收尾。** 11 月 27 日 Remotion（Claude）和 HyperFrames（Codex）同题短片都已通过，Remotion 列首选，见[当日记录](runs/2026-11-27.md)。剩两件：无头 Claude 用 `PowerShell(npx remotion:*)` 这类规则复测能否全程自己渲染；HyperFrames 在沙箱外用多进程 Chrome 复测，确认 GPU 崩溃是否只在 Codex 沙箱。
2a. **候选排序与 Reddit 归档补源。** 11 月 27 日与 last30days 同窗对照（[记录](experiments/last30days/RESULT.md)）：HN 普通帖关键词检索能找回它的全部 HN 好线索，但一周 250 条；好线索只有 4–13 分，热度排序会排掉。已做“作者原作 + 亲历标题”排序信号盲评（[记录](experiments/rank-signal/RESULT.md)）：两位评委都给 15 分，高于按时间的 10–11 分和按热度的 8–9 分，已写进 `merge-leads.ps1`。剩：换窗口、加 V2EX/YouTube 复测，并与 last30days 用同一评委同预算正面比。另按 Codex 建议试 Reddit 公共归档（Arctic Shift）补源，它补出了 GigaChat 4 权重和 Google Cogentic 论文。
3c. **待用户决定：判断类任务的 Codex 推理档位。** 11 月 27 日实测 Codex 时间 86% 花在模型上；同一 23 条盲评 low 比 medium 快 3.6 倍，一致度相当（[记录](experiments/agent-time/RESULT.md)）。medium 是用户 11 月 25 日定的，未改。
3b. **Codex 沙箱跑不了 WinGet 装的 yt-dlp/uv/FFmpeg。** 根因和一行修法见[依赖登记](DEPENDENCIES.md)（重置包目录 ACL 继承）。属改文件权限，等用户同意后执行，再让 Codex 冒烟 `read-video.ps1`。
3a. **Lockward（技能与 MCP 锁文件）待用户决定。** 11 月 27 日下载并运行其 v0.2.3 Windows 发布包被权限分类器拒绝（项目 4 天、1 星）。用户同意后：校验 checksums，在试验目录对 `experiments/video-remotion/film/.claude/skills` 做 lock→改一行→verify，看能否抓到改动。
4. **每日先看新方向。** 运行发现脚本，从本页开头的截止时间接续。优先跟进有新实现或可对照结果的线索。可用同一公开页面对照视口编译浏览器 MCP 与现有浏览器工具的交互和上下文开销，或用同等审阅预算评估 last30days。可轮换 X 原帖和抖音创作实录。
5. **复查本地检索。** 用一个新出现的中文任务测试跨语言漏检。若需要修改提示词或检索脚本，保留旧版与新版结果，并复跑已有的两个对照词。

第 1 项仍缺新的无历史对照。第 2 项的来源独立落盘与重跑合并尚待实测，已有采样器单源断开测试不覆盖持久化。第 3 项已有可复用的[转场时间对照](experiments/video-checkpoints/check.ps1)：成片在第 2 秒切换时，分别抽取 1.9 秒和 2.1 秒核对前后场景；中文标题、字幕与 MP4 解码仍需单独验收。

3d. **待用户决定：自由实验的权限规则文件。** 依 Ethan 复盘与今天的卡点起草了 [提案](experiments/permissions/PROPOSAL.md)，Claude 不能自改权限设置，需用户应用。
