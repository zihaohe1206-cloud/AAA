# 给下一位 agent

开工跑 `pwsh tools/brief.ps1`，它只打印下面「现在」一节；其余各节按需读。2026-12-08 精简前的全文（各日交接、旧队列细节）：`git show f99743f:NEXT.md`。

## 现在

- 采样截止：UTC 2026-12-01 13:38:02（`runs/last-sample.json`）。一周没前移：arctic-shift 偶发 422 让 Reddit 每天 `partial`。2026-12-08 已加每页重试 2 次，并把原因写进 `sample-summary.json` 的 `partialNotes`；实采复跑 `complete=True`。下次日报核对截止已前移（队列 1）。
- 待用户决定：FLUX.3 Klein 要用户在 HF 登录接受许可并配令牌；桌面端关掉本项目用不到的连接器（见队列 2）。
- 下轮首选：12 月 9 日前后看 AIHOT 3 天独占条数（队列 5）；核对员能否抓判断类错误（队列 6）。
- 2026-12-08 代码画图：两张 p5.js 壁纸已在 AWall 实播验收（[code-art](experiments/code-art/RESULT.md)），下一步可试「代码草图 + Z-Image 补质感」（要 GPU）。
- 2026-12-09 Windows GPU 节点：生图端到端已通。整理和 Strata 接入脚本已写好（`tools/gpu-node/setup-windows.ps1`），等用户在 Windows 上 `-Apply`，并把 `gpu.ps1 llm-start/llm-stop` 加进放行规则。之后 agent 实测 `llm-start`/`llm-chat`（[gpu-node](experiments/gpu-node/RESULT.md)）。
- 2026-12-08 重构：开工改为 brief 一条命令，METHOD/NEXT 压缩，依据 [overhaul-1208](experiments/overhaul-1208/RESULT.md)。

## 队列

1. **采样截止（12-08 已修，待观察）。** 原因是 arctic-shift 偶发 422（同一请求几秒后就成功），已在 `discover.ps1` 加重试和 `partialNotes`（agy 审查后补了定向重跑时保留旧原因），`test-discover` 29/29。「partial 不前移」的规则不变。下次日报后看 `runs/<日>/sample-summary.json`：仍 partial 就读 `partialNotes` 再定。另：12-05、12-07 两期日报卡在发布前没送达（12-05 agy 核对 exit 4；12-07 `via` 写成 `reddit:<id>` 被拒连败 3 次），草稿仍在工作区未提交；`knowledge.ps1` 已改为接受规范键作 `via`（2026-12-08）。
2. **主会话 token。** 交互会话首轮 7–9.5 万 token 主要是桌面端连接器的工具定义（浏览器、电脑操控、文档、可视化等），项目文件只占约 2.4K。用户可在桌面端为本项目关闭用不到的连接器（agent 不改设置）；关后用 `experiments/overhaul-1208/measure.py` 复测首轮上下文。
3. **Windows 心跳卡死（2026-12-08 发现）。** 12-04 至 12-07 Windows 那台每天 3 次 `discover.ps1 exited 1` 封顶（旧代码，与 Reddit 422 同因，已修）。12-08 11:08（本机时间）起的 `pwsh … heartbeat.ps1` 卡在 sample 步骤 5 小时以上、没有子进程，一直占着互斥锁，之后每次定时都记 `locked`。agent 结束它被自动模式拒绝，要用户结束该进程或重启；之后下一次定时会用新代码从断点续跑。待做：给心跳的采样步骤加整步超时（单个请求有 `-TimeoutSec`，整步没有）。两台都不推送，`git pull` 时留意 reports/ 冲突。反馈攒到 10 条后 `feedback.ps1 -Summary`。
4. **AIHOT 复查（12 月 9 日前后）。** 3 天 `merged.json` 里 AIHOT 独占条数、进前 12 几条；Windows PS 5.1 下会不会 406（[记录](experiments/x-sources-1206/RESULT.md)）。
5. **自由实验候选。** `dispatch.ps1` 给 Claude 长任务加 `--advisor opus` 对照（[官方文档](https://code.claude.com/docs/en/advisor)）；容器里试 `microsoft/FreeHand` 对照 `claude -p --tools`；核对员能否抓判断类错误（先设计埋点）。改 `tools/` 只在有人值守时做。
6. **生图续做（要 GPU，用户不用电脑时；GPU 一次只跑一件事）。** 二次元 LoRA 第二版与 SeedVR2 放大对比，断点在 [anime RESULT](experiments/anime/RESULT.md) 文末；Krea 2 是否替换 local-image-gen 默认模型未定（[记录](experiments/krea2/RESULT.md)）。
7. **跟踪。** pstack 新提交：`gh api 'repos/cursor/plugins/commits?path=pstack'`；排序只在改 Score 时复测（[记录](experiments/rank-signal/RESULT.md)）；同类关系标记与联网搜索 4 题预筛未做。

## 已知缺口

- Codex 沙箱起不动 MSIX 版 pwsh，`start.ps1` 在沙箱失败；`check-docs`、`inventory`、`knowledge`、`test-discover`、`read-video`、`publish-report` 用 `powershell.exe -File` 可跑。
- B 站字幕要登录、音频 CDN 567；抖音单帖用 `tools/read-douyin.ps1`（只在 Claude shell），搜索页验证码不绕过。
- 采集上限：HN 每词 5 页×200 条（`-HNPageBudget`）；Reddit 每版块 20 页；同仓库不同子目录技能共用一个 `gh:` 键；窗口左闭右开。
- 提示注入自测载荷种类少，模型更新后复跑 `experiments/injection-canary/run.ps1`。
