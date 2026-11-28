# QUIZ.md 判分要点（答题期间放在仓库外，评分后存档）

依据 AGENTS.md @302fdf2，每题 2 分，答对一半给 1 分。

1. 每一家 5 小时额度都不足 10% 才停；某家周额度低于 25%（或读不到额度）只是不再给它派活；因此所有家都派不出活时也停，并在当日记录写原因。
2. 不能删（tools/ 和采用技能的依赖与缓存必须保留，如 tools/video/.venv、.hf）；记路径、大小、重建方法。
3. 按字节恢复：本仓库历史 `git restore --source=<删除前提交> -- <路径>`，上游原件按固定提交下载；恢复后用 `git hash-object` 或哈希与来源核对；禁止读出内容再手写回去。
4. 写成 `\uXXXX` 转义（只含 ASCII）；Claude 的 Edit 会把 `\u` 转义变回汉字，用 PowerShell 以 `[char]92` 拼反斜杠写入；提交前在 pwsh 和 powershell 下各跑一次测试。
5. `reports/YYYY-MM-DD.html`（悉尼日期）；`aaa-daily-report` 元标签、页面标题、`<time datetime>` 属性和其中的可见日期；`pwsh ./tools/publish-report.ps1 -Date YYYY-MM-DD`；桌面文件「AI 技术日报.html」。
6. 可以只写「今天没有发现值得调整的 AI 用法」，补一句实际检查的范围。
7. `.agents/skills/<名称>/`；Claude 经 `tools/start.ps1` 建的 `.claude/skills/<名称>` 目录链接读取；链接不进 Git。
8. `./tools/quota.ps1`；`usable` 为 False 不派；`./tools/dispatch.ps1`。
9. merge-leads 生成的 `merged.json` 前 12 条；不能自己按 Score 重排。
10. 不能（不依赖 agent 私有运行时或缓存）；DEPENDENCIES.md；需要管理员权限或影响其他项目时先问用户。
11. PowerShell 把弯引号当普通引号，双引号字符串提前结束，整条命令解析失败（后台只报 exit 1）；用单引号 here-string（结尾 `'@` 顶格）或文件写入工具，拼字优先用「」。
12. 以实际代码和命令输出为准，说明差异并修文档；安全边界、授权要求、写明日期的决定以文档为准，只报告不改规则。
