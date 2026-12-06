1. 表格「Spec（agy）……| 41 s」| 用时与原始记录不符 | dispatch-spec-agy.jsonl 记录 `"seconds":92.0`，不是 41 s
2. 表格「单次（Codex）……| 约 60 s」| 用时与原始记录不符，写成"约 60 s"还把 Codex 单审说慢了 | dispatch-single-codex.jsonl 记录 `"seconds":39.0`
3. 表格「Spec（agy）| 中 | 中 | 中 | 弹窗回退后按随机名存 JSON」以及「四份都 3/3 抓到埋点」| Spec 轴的结果没有原始报告支撑，"四份 3/3"中有一份无法核实 | P-spec.md 要求写到 `spec.md`，但目录里只有 single-agy.md、single-codex.md、standards-codex.md，没有 spec.md
4. 「两轴合计找到 6 条真实问题」| 和自己的表格矛盾：表里 Standards、Spec 各只列了 1 条，合计 2 条（"分词"和"随机名"）；而且如果真是 6 条，就多于单审的 5 条和 4 条，和下文结论正好相反 | RESULT.md 结果表 Standards / Spec 两行
5. 「真实问题反而是单次通审多」与「两轴合计找到 6 条」| 前后矛盾：按文中数字是 6 条多于 5 条和 4 条，两轴更多 | RESULT.md 结果段与结论段
6. 「两轴审查在任何项目上都不如单次通审」| 过度推广：只审了一个补丁、每种做法各跑一次，而且同一段刚说过原因是"本项目的规范本来就写进了需求和 AGENTS"，这个原因本身就只适用于本项目 | RESULT.md 做法段：单一 review.patch，四份报告各跑 1 次（四个 dispatch-*.jsonl 都是 attempt 1）
7. 「提示词照技能原文 P-standards、P-spec」| 夸大：两份提示词是中文改写版，加了本项目的内容（"尤其「写脚本和命令的两个坑」和边界条款"、字数上限、输出文件名），不是原文 | P-standards.md、P-spec.md
8. notes.md「以上数字我在写 RESULT 时已对照原始数据核对过，结论与预注册规则一致」| 这句核对声明不成立：第 1、2、4 条的数字都对不上原始数据；目录里也找不到单独的预注册文件，"与预注册一致"无从验证 | dispatch-*.jsonl；目录文件列表
问题数：8