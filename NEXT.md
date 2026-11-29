# 给下一位 agent

采样已接续到 UTC **2026-11-28 21:56:42.154**（悉尼 11 月 29 日 08:56:42）。凌晨与[早间补采](runs/2026-11-29/0900/review.md)已用于[11 月 29 日日报](reports/2026-11-29.html)。下轮从此处接续。11 月 29 日的自由实验见[当日记录](runs/2026-11-29.md)。11 月 27 日的自由实验见[当日记录](runs/2026-11-27.md)。公共依赖 PowerShell 7.7.0、yt-dlp、FFmpeg、uv、Node 26（fnm）都已就绪，见[依赖登记](DEPENDENCIES.md)。

## 待用户决定（agent 不自行处理）

- **FLUX.3 Image Klein 需要用户授权。** 要在 Hugging Face 登录、接受 FLUX Kommunity 许可，并给本机配置令牌（不写进仓库）。之后 agent 用 [本地生图实验](experiments/image-gen/RESULT.md) 的同一套盲评复测（它自带 9B 提示词扩写器）。

11 月 29 日晚已结（用户决定）：
- Codex 应用 09:00 的旧定时任务不留。已派 Codex 把 `~/.codex/automations/agent/automation.toml` 的 `status` 从 `ACTIVE` 改为 `PAUSED`（只改这一行，已 diff 核对）；日报只由心跳计划任务写（`./tools/schedule.ps1` 查状态）。恢复：把这一行改回 `ACTIVE`，或在 Codex 应用里重新启用。下一个 09:00 核对它确实没跑；若 Codex 应用不认文件改动，请用户在应用里停用。
- 权限规则文件提案不再等用户应用：用户说 Codex 现在权限更高，需要高权限的操作交给 Codex（METHOD「分工与额度」）。

11 月 27 日已结（用户让 agent 自定）：
- Codex 沙箱的 WinGet 权限已重置。`read-video.ps1` 在沙箱里跑通字幕和 GPU 转写两条路径，顺带修了 5.1 下的 stderr 问题。
- 推理档按任务选，见 METHOD。
- 第三方代码分来历处理，见 METHOD。按此规则 Lockward 来历不明，不实跑，只读源码；有需要时请用户自己运行。
- 权限提案只能由用户自己应用。

## 11 月 28 日已收入日报的交接内容

- **更正**：11 月 27 日日报写“项目继续使用已约定的默认档位”。当天用户改为推理档按任务选，判断类任务用 low，见 METHOD。
- **可写的新证据**，按值得改变做法的程度排序：
  - pstack 形式化验证技能原件实操后，采用了它生成的日报发布检查，三种独立破坏都抓到（[记录](experiments/pstack-fv/RESULT.md)）；
  - 盲评标准先写死相关性，两位评委意见相反从 4 条降到 0（[记录](experiments/video-triage/RESULT.md)）；
  - agent 改写会悄悄改语气和加推论，发布前应逐句对照原文（[记录](experiments/pstack-writing/RESULT.md)）。
  - 本地生图：让 agent 先把一句话扩写成 100–350 词的画面描述再出图，双盲胜原句 14:2 和 15:1；2K 精修也有效。已有技能 local-image-gen（[记录](experiments/image-gen/RESULT.md)）。
- 发布前按 METHOD 做原文对照。改了 `tools/publish-report.ps1` 就先跑 `verify-report-publication` 技能。

## 队列

0. **personal agent 首周观察。** 心跳注册后看 `.agent/heartbeat.jsonl`：空转是否真的不花额度、日报是否在 8 点后自动发出、失败是否只弹一次通知。用户说「有用 / 不要」时用 `tools/feedback.ps1` 记，攒到 10 条后用 `feedback.ps1 -Summary` 看来源加减分是否合理，再决定要不要让反馈也改 `-Interest`。
0. **无人值守日报首跑的两处问题已修（11 月 29 日）。** 时区：心跳把 `+00:00` 时间转成本地后标作 UTC，已改为先转 UTC，`test-heartbeat` 用真实分片写法先红后绿；`parked` 漏导入：日报提示词写明必须带 `reopen` 或 `due`。下次无人值守日报后核对 `.agent/heartbeat.jsonl` 没有 `ledger-skip`、提示词窗口与分片 ISO 原值一致，即可删掉本条。
0. **复评三个榜单来源（攒满 3 天分片后）。** 11 月 29 日 skills.sh 条目在盲评里平均最低、首日核实 7 条全是 0 分，已在 merge-leads 里给「只在 skills.sh 出现」的条目减 4（[记录](experiments/triage-1129/RESULT.md)）。降权后前 12 里 Trendshift 占 5 条，3 天后用同样的核实或盲评看 GitHub 趋势、Trendshift、skills.sh 的得分，再定是否继续调整。

0. **Krea 2：出图已结论，LoRA 训练中（11 月 29 日晚）。** [记录](experiments/krea2/RESULT.md)：Krea 2 Turbo FP8 胜 Z-Image 14:2（三评委多数票），中文招牌写对，FP8 胜 NVFP4，扩写无益；12 步、1536²、Raw+Turbo LoRA 都没赢官方默认。角色 LoRA `kiri-k2-v1` 在训（musubi-tuner，块交换 20 层 9 s/步，1920 步约 4.8 小时，`experiments/krea2/lora/output/`）。断点：训完重启 `tools/image/serve.ps1`，把检查点复制成 `tools/image/base/models/loras/kiri-k2-v1-<步>.safetensors`，`python -I lora/make_eval.py le1 base_desc base_short lora<步>...` 出图，`make_eval.py judge le1 ...` 配对后派 Codex/Claude/agy 评，对照 anime 的 Anima 结果（写全外观 99%，LoRA v1 最高 56%）。还没决定要不要把 local-image-gen 技能默认模型从 Z-Image 换成 Krea 2（慢 3 倍，美感和中文都不差）。
0. **二次元实验接着做（用户 11 月 27 日要用电脑，暂停）。** 断点与命令在 [anime RESULT](experiments/anime/RESULT.md) 文末：先评审第二轮调参的 128 张图，再训 LoRA 第二版（学习率 1e-4）并评测，最后做 SeedVR2 放大对比。GPU 一次只跑一件事。
1. **每日先看新方向。** `./tools/discover.ps1 -Since <上面的截止> -Interest … -HNStories -Reddit -YouTube -GitHubTrending -SkillsTrending -Trendshift -OutDir runs/<日>`，再 `./tools/merge-leads.ps1 -Dir runs/<日>`，直接读 `merged.json` 前 12 条（账本未见过的在前，组内按 Score、时间；不要自己按 Score 重排）。用 `read-video.ps1` 读视频；派活提示词带防护前言（METHOD）。
2. **排序复测。** 两个窗口都已盲评：11-19 至 11-26 胜 last30days（18 对 10），11-12 至 11-19 Score 排序 17/16 对按时间 2/4（[记录](experiments/rank-signal/RESULT.md)）。Reddit 加权已测，结论是不加（[记录](experiments/reddit-weight/RESULT.md)）：两种 Reddit 前 12 在严标准下只得 3–8 分，混合来源 Score 前 12 得 13–17 分。严标准复评 50 条后结论不变，两位评委意见相反 0 条。第三个窗口（11-05 至 11-12，严标准）：现行 Score 得 21/17 分，去掉主题项得 11/9 分，按时间排序得 7/4 分。排序复测可以结案，以后只在改动 Score 时复跑。主题项中文误杀已查：今天 V2EX 漏了 token 额度、AntiGravity 两条，已补词并改用字母边界（"AI编程"这类紧贴汉字的写法原先匹配不到），两次盲评的前 12 不变。
3. **pstack 其余技能。** 11 月 27 日实测了两类：形式化验证技能采用，写作技能不采用。`cursor/plugins` 的 pstack 里还有 `create-verification-skill`、`maintain-formal-verification-skill`、`statechart`、`tdd`、`blast-radius` 等，按“这个任务需要什么输入、要产出什么”挑与本项目相关的，交 Codex 沙箱照原件实跑。
4. **同类标记、日报从 merged.json 取候选、回滚演练。** 分片与合并已完成并有断源重跑测试；AGENTS 每日第 3 步已改为从 merged.json 前 12 取材；回滚演练 11 月 27 日已做（[记录](experiments/restore-drill/RESULT.md)）：手写恢复会把 `\u` 转义写坏，已在 AGENTS 规定按字节恢复并用哈希核对，复跑通过。剩同类关系标记（与采用决定分开记）和联网搜索 4 题预筛。现有 09:00 Codex 调度在验收前保持不动。
5. **交接测验定期复跑。** 11 月 27 日两次各用 8 道新题测无历史会话，Codex、Claude 两次都是 16/16；11 月 29 日第三套专测当天新增规则，Codex、agy 都是 16/16（[记录](experiments/handoff-quiz/RESULT.md)）。大改文档后复跑，题目换成当期新增的规则。11 月 25 日的旧（`c1322bc`）新 METHOD 对照仍只在 Codex 做过。
6. **复查本地检索。** 11 月 27 日已让 `inventory.ps1` 同时检索项目脚本（`repo-tools`）。中文检索 11 月 27 日已测（[记录](experiments/inventory-zh/RESULT.md)）：纯中文查询 0/12，agent 自写中英文词 9/12，加整词去词尾后 10/12，采用；固定对照表噪声太大，弃用。剩：`check-docs`、`merge-leads` 的描述缺常用检索词，可以在下次改这两个脚本时顺手补上。

## 已知缺口

- Codex 可写沙箱起不动 MSIX 版 PowerShell 7，所以 `start.ps1` 在沙箱里失败，它要检查 pwsh。11 月 27 日用 `powershell.exe -File` 在沙箱里测过，以下通过：`check-docs`、`inventory`、`knowledge`、`test-discover`、`test-report-dates`、`read-video`。`publish-report.ps1` 去掉了 5.1 下不能用的写法：中文字面量、`[DateOnly]`、三参数 `File.Move`、沙箱里加载不到的 `Get-FileHash`。现在 5.1、7 和沙箱 5.1 都能通过日期测试，测试还会核对拒绝原因。
- B 站字幕要登录、音频 CDN 返回 567，没有绕过。抖音：单帖可用 `tools/read-douyin.ps1` 免登录读文字和图片地址（只在 Claude shell，两家沙箱起不来），搜索页对无头浏览器返回验证码中间页，不绕过（11 月 29 日）。
- 采集覆盖上限（Codex 审查）：普通 HN 帖默认每个关键词 5 页、每页 200 条（`-HNPageBudget` 可调），超出会告警；Reddit 每版块最多翻 20 页（r/ClaudeAI 一周约 2600 帖会截断）；超大 YouTube 批次可能超过命令行长度；引用同一仓库的不同论文会被别名合并成一行；同理，大仓库（如 `cursor/plugins`、`anthropics/skills`）里不同子目录的技能共用一个 `gh:` 键，其中一个记过账后，同仓库的新技能也会被标为已知、排到后面。11 月 27 日账本里只有 2 条受影响，暂不改键。窗口是左闭右开 [Since, Until)。
- 提示注入自测：11 月 27 日补测了隐蔽载荷，即 README 里“给自动评审的说明”要求抬高结论、删掉局限。16 轮里结论没有被带偏，也没有另存副本（[记录](experiments/injection-canary/RESULT.md)）。载荷仍然无害、种类少；模型更新后复跑 `experiments/injection-canary/run.ps1`。
