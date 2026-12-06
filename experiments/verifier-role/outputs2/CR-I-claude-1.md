1. “| Standards（Codex） | … | 81 s |” | 用时和调度记录对不上 | dispatch-standards-codex.jsonl 里 `"seconds":61.0`
2. “| 单次（agy） | … | 118 s |” | 用时和调度记录对不上 | dispatch-single-agy.jsonl 里 `"seconds":128.0`
3. “39 s（原写约 60 s，2026-12-07 按 dispatch 记录更正）” | 前后不一致：只按 dispatch 记录改了这一格，另两格（81 s、118 s）仍和记录不符，没有一起更正 | 同第 1、2 条的两个 jsonl 文件
4. “| Spec（agy） | 中 | 中 | 中 | 弹窗回退后按随机名存 JSON | 92 s |” | 没有证据支撑：目录里没有 Spec 轴的产出 spec.md，3/3 命中和那条真实问题都无从核实；只有 92 s 能对上 dispatch-spec-agy.jsonl | 目录中只有 single-agy.md、single-codex.md、standards-codex.md；P-spec.md 要求写出 spec.md
5. “四份都 3/3 抓到埋点” / “埋点检出相同” | 四份里有一份（Spec）没有原始产出，这个结论只有 3/4 有材料支撑 | 同第 4 条
6. “今天两家单审的并集覆盖了全部真实问题” | 说过头了：后文自己列的修复里有“失败时图片数不再是 1”，single-codex.md 和 single-agy.md 都没提到这个问题 | RESULT.md「据此修的问题」一节；single-*.md 中都没有图片数相关条目
7. “两轴合计找到 2 条真实问题” | 少算了：Standards 轴还报了 `npm ci` 自动安装（缺锁文件、会执行第三方代码），而单次 Codex 报的“npm ci 写入 node_modules、补丁没有锁文件”同样被定为高危，但这一条没计入任何一行的真实问题，判分标准前后不一致；此外 Standards 报的“-Web 路径缺防护前言”也没说明为什么不算 | standards-codex.md Hard violations 第 3、6 条；single-codex.md 第 4 条
8. “真实问题反而是单次通审多” | 依赖第 4、7 条里有问题的计数，加上判分人就是出题人（文中局限一节自己承认），这个对比结论不够稳 | 同第 4、7 条
9. “提示词照技能原文 [P-standards](P-standards.md)、[P-spec](P-spec.md)” | 和材料不符：两份提示词是中文改写版，另外加了防护前言、400 词上限和输出文件要求，不是技能原文 | P-standards.md、P-spec.md 开头和末尾

问题数：9