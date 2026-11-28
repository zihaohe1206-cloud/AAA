# 09:00 日报补采

上一批 HN 分片截止于 UTC 11 月 28 日 18:04:51。接续采到 UTC 21:56:42（悉尼 11 月 29 日 08:56:42），新窗口单独保存以便复查凌晨的依据。[本窗口候选与分片计数](merged.json) 共 9 个来源分片，去重后 69 条。两个窗口的趋势快照有重叠，不能相加当作独立发现。

| 打开的线索 | 取舍 |
| --- | --- |
| [AgentWitch](https://www.agentwitch.com) 和 [Gemini DemoLab](https://github.com/google-gemini/demolab) | 分别看了跨会话保留经验、并行研究的方法。前者未与本项目的交接方式比较，后者的偏好率是作者自测，均暂不替换。 |
| [Aethens](https://github.com/beastrog/aethens) | 作者演示了评测器可能接受错误结果。本项目已有独立验收和负例；上游在 Linux Docker 测过，本机未跑。 |
| [Dash 作者页](https://dashcanvas.dev/) 和 [TurboTap 原仓库](https://github.com/Maxteabag/turbotap) | 从 HN 官方 API 的投稿链接核对。Dash 有试用期，本项目已有多 CLI 调度；TurboTap 需要 Mac、Xcode 和真 iPhone，两项均未试用。 |
| [Reddit 的低成本编码比较](https://www.reddit.com/r/ChatGPTCoding/comments/1y7uuim/) | 帖子正文已被过滤，标题里的 15 倍无法从该页核实，落选。 |
| [Antigravity 协作者回复](https://github.com/google-antigravity/antigravity-cli/issues/1890) 和 [论坛原测](https://discuss.ai.google.dev/t/antigravity-cli-custom-agents-agent-use-4x-the-gemini-quota-of-the-default-agent-reproduced-on-1-5-18/206231) | 核对了默认与自定义 agent 消耗额度有差异。另用[本机原始六次读数](../../../experiments/agy-agent-quota/measure.jsonl)复算，默认平均消耗 0.0527 个周额度百分点，自定义平均 0.2097 个，约 3.98 倍。每组只有三次，生成的 token 数也有差异。 |

交接时注意时区。凌晨 HN 分片的 `until` 原文是 `2026-11-28T18:04:51.9703250+00:00`，本机 PowerShell 7 默认解析后格式化成 `2026-11-29 05:04:51`。复用已有合并表时，传给写作 agent 的窗口误把后者标作 UTC。以本补采分片的 ISO 时间接续，下一轮用同一分片验证修复。
