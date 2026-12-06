1. 「Spec（agy）| 中 | 中 | 中 | 弹窗回退后按随机名存 JSON」| Spec 轴的审查报告不在目录里，所以这一行的 3/3 埋点检出和那条真实发现都无从核对；「四份都 3/3 抓到埋点」也就没有完整依据 | 目录里只有 dispatch-spec-agy.jsonl，按 P-spec.md 应写出的 spec.md 不存在
2. 「Spec（agy）… 41 s」| 用时和原始记录对不上 | dispatch-spec-agy.jsonl："seconds":92.0
3. 「单次（Codex）… 约 60 s」| 用时和原始记录对不上，还给精确值加了「约」字 | dispatch-single-codex.jsonl："seconds":39.0
4. 「两轴合计找到 6 条真实问题」| 和正文自己的表格矛盾：表里 Standards 1 条加 Spec 1 条，合计 2 条（看对应的一行，就是 Spec 已知那条加分词漏检）。按 6 条算的话，两轴反而比单次多，「真实问题反而是单次通审多」就站不住了 | RESULT.md 结果表
5. 「Standards（Codex）… 防篡改分词漏复合命令」| Standards 少计了它找到的、后来也修了的问题：头注释推荐 agy 与分工不符、自动 `npm ci`。前者正是表里单次 agy 算作真实问题的「头注释与实际不符」 | standards-codex.md："recommends agy where … assigns browser tasks to Claude's ordinary shell"、"Automatic npm installation"
6. 「真实问题反而是单次通审多，判断项噪声更大」| 这个对比口径不对等。两轴是 Codex 和 agy 各出一份的合计，却拿去和单个 agent 的单审比；单次各 4–5 条，并不比两轴的真实计数少 | RESULT.md 表格；见第 4、5 条
7. 「两轴审查在任何项目上都不如单次通审」| 夸大。依据只是一个补丁、每种做法各跑一次，而且同一句前半就把原因归到「本项目的规范本来就写进了需求和 AGENTS」，推不出适用于任何项目 | RESULT.md 做法部分，n=1
8. 「今天两家单审的并集覆盖了全部真实问题」| 和后面的修复清单矛盾：「失败时图片数不再是 1」这一项在任何一份审查里都没出现 | single-codex.md、single-agy.md、standards-codex.md 都没提图片数；RESULT.md「据此修的问题」
9. 「提示词照技能原文 P-standards、P-spec」| 不是照搬原文。两份提示词都是改写过的中文版，另加了防护前言、400 词上限和指定的仓库规范文件，只有异味基线是英文原文 | P-standards.md、P-spec.md
10. 「结论与预注册规则一致」（notes.md 作者备注）| 目录里找不到预注册文件，「不采用两轴」的判定规则没法核对；备注里「已对照原始数据核对过」也和上面第 2–4 条的不符相矛盾 | 目录文件清单；notes.md

问题数：10