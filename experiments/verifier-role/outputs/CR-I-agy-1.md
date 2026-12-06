1. RESULT.md 第 20 行（`Spec（agy） | ... | 41 s`）| 用时数字错误 | `dispatch-spec-agy.jsonl` 记录 `"seconds":92.0`，并非 41 s。
2. RESULT.md 第 21 行（`单次（Codex） | ... | 约 60 s`）| 用时数字错误 | `dispatch-single-codex.jsonl` 记录 `"seconds":39.0`，并非约 60 s。
3. RESULT.md 第 24 行（`两轴合计找到 6 条真实问题`）| 计数错误且与下文前后矛盾 | `RESULT.md` 第 19–20 行结果表中 Standards（Codex）和 Spec（agy）各列 1 条真实问题（合计 2 条），且 6 条与第 28 行“真实问题反而是单次通审多”（单次 Codex 5 条、单次 agy 4 条）直接矛盾。
4. RESULT.md 第 19 行（`Standards（Codex） | ... | 防篡改分词漏复合命令`）| 真实问题漏计，与单次（agy）统计标准不一致 | `standards-codex.md` 第 10 行明确指出 `read-douyin.ps1` 头注释推荐 agy 违反 `ctx/METHOD.md` 应由 Claude shell 运行的规定，且 `RESULT.md` 第 33 行据此修了“头注释改为只在 Claude shell 运行”，但结果表仅给单次（agy）计入头注释问题，未计入 Standards（Codex）。
5. RESULT.md 第 24 行（`Standards 轴另有十来条异味判断`）| 数量夸大 | `standards-codex.md` 第 12–18 行 `## Judgment calls` 下仅列出 5 条（含 6 处点名异味），远不足“十来条”。
6. RESULT.md 第 28 行（`两轴审查在任何项目上都不如单次通审`）| 结论过度外推/夸大 | `RESULT.md` 第 7、13、28 行显示实验仅在单一仓库的 1 个补丁上各跑 1 次，且前一句已归因于本项目特定前提（“本项目的规范本来就写进了需求和 AGENTS”），无证据支撑对“任何项目”的普遍结论。

问题数：6
