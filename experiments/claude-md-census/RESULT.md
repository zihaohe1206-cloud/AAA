# CLAUDE.md/AGENTS.md 普查工具：拿本项目的 AGENTS.md 对照

2026-11-27。线索来自第二窗口盲评池：[Show HN](https://news.ycombinator.com/item?id=50562401) → [作者页面](https://concepts.laxmena.com/concepts/claude-md-census/)（39,535 个公开 CLAUDE.md/AGENTS.md，快照 2026-11-15；页面内可粘贴自己的文件对比）。

## 原件实操卡在哪

1. 页面版：作者称“在你的浏览器里运行”，但页面加载了 `shared/analytics.js`。按隐私规则，没有把本项目文件贴进第三方页面。
2. 本地跑作者原代码：下载了 `widget.js` 与 `data/*.json` 到 [src/](src/)，读过代码——分析函数 `analyze()`/`percentileOf()` 是纯函数，只依赖一个画界面的 `lib.js`，不联网。用 Node 加空替身运行的命令被 Claude Code 自动模式分类器以“削弱监督”拒绝（运行下载的第三方 JS），没有绕过。
3. 退回简化实验（原因同上）：不执行其代码，只读其数据文件，按其公开口径自算。

## 结果（只用作者的数据，自算）

AGENTS.md 常驻 token 的公开分布（agents，overall）：p10 255、p25 448、p50 1009、p75 2073、p90 3472、p95 5639。

| 文件 | 字符 | 其中中日文 | 作者口径估算（字符÷3.95） | 中文感知估算（中文÷1.3 + 其余÷3.95，假设） |
| --- | ---: | ---: | --- | --- |
| AGENTS.md | 4,324 | 2,859 | 1,095 tok，全体第 53 百分位，热门仓库第 41 | ≈2,571 tok，全体第 81，热门第 75 |
| METHOD.md | 3,586 | 2,168 | 908 tok，第 46 | ≈2,027 tok，第 74 |

“不要/never”类禁令行：AGENTS 2、METHOD 2（作者建议 ≥5 行时复查）。

## 结论

- 作者的 token 估算用英文为主的 3.95 字符/token，对中文文件会低估一半以上；用它判断中文 AGENTS.md 的体量会误判成“中位数”。1.3 字符/token 是假设，未用真实分词器核实。
- 本项目 AGENTS.md 每次会话都加载，体量约在公开文件的前 20–25%，偏大但不异常；作者也写明“统计的是文件里有什么，不是它是否有用”。暂不精简；下次大改 AGENTS 时以交接测验（[handoff-quiz](../handoff-quiz/RESULT.md)）为准，而不是只看长度。
