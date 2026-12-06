1. “Spec（agy）……弹窗回退后按随机名存 JSON”以及“四份都 3/3 抓到埋点” | Spec 这一行的检出结果和真实问题都没有原始报告可查。P-spec 要求写出 spec.md，但目录里没有这个文件，所以 Spec 轴的“中/中/中”和“3/3”都无法核实 | 目录里只有 standards-codex.md、single-codex.md、single-agy.md 三份报告；P-spec.md 写明“写到 `spec.md`”
2. 表格中 Spec 用时“41 s” | 和调度日志对不上 | dispatch-spec-agy.jsonl 记的是 "seconds":92.0
3. 表格中单次（Codex）用时“约 60 s” | 和调度日志对不上，实际要短得多 | dispatch-single-codex.jsonl 记的是 "seconds":39.0
4. “两轴合计找到 6 条真实问题” | 和表格自相矛盾。表里 Standards 1 条（分词漏检）加 Spec 1 条（随机名存 JSON），合计只有 2 条 | 见 RESULT.md 表格第 1、2 行
5. “两轴合计找到 6 条……单次 Codex 找到 5 条、单次 agy 4 条”与结论“真实问题反而是单次通审多” | 按文中的 6 条算，两轴比任一单次都多，和结论方向相反；按表格的 2 条算，6 这个数字又是错的。两种算法都和结论对不上 | RESULT.md 的“结果”段与“结论”段
6. “两轴审查在任何项目上都不如单次通审” | 过度外推。全文只有一个补丁、一次运行、3 个埋点，而且同一句话自己给的理由是“本项目的规范本来就写进了需求和 AGENTS”，这个理由只适用于本项目 | RESULT.md 的“做法”段只有一份 review.patch，每个条件只跑了 1 次（四个 jsonl 都是 attempt:1）
7. “今天两家单审的并集覆盖了全部真实问题” | 后文修复清单里有一项“失败时图片数不再是 1”，这一项在 single-codex.md 和 single-agy.md 里都没有出现，所以说并集覆盖全部不成立 | single-codex.md 和 single-agy.md 都没提到图片数；RESULT.md“据此修的问题”段
8. “提示词照技能原文 [P-standards]、[P-spec]” | 提示词并不是原文照搬，而是加了本项目的定制内容。P-standards 特意点出“尤其「写脚本和命令的两个坑」”，这恰好就是埋点 1（ASCII 规则）所在的章节，等于给 Standards 轴提示了答案，“埋点检出相同”这个比较因此受到污染 | P-standards.md 第 4 行；P-spec.md 是自写的中文任务说明
9. “回归：……也判 `check-tampered`（[tamper-test2](../security-audit/tamper-test2/)）” | 证据在当前目录之外，回归结论无法核实 | 当前目录里没有 tamper-test2 或任何回归记录

问题数：9