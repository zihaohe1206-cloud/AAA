# 采样补上 skills.sh 趋势榜（2026-11-29）

## 依据

用户转来的抖音视频列了 skills.sh 安装量前 10 的技能。它们在 `https://www.skills.sh/trending`（24 小时安装量）当天的名次：design-mobile-apps 6、reddit-automation 13、find-skills 14、agent-browser 15、hyperframes 16、media-use 17、hyperframes-cli 18、hyperframes-registry 19、grill-me 47、grill-with-docs 61——10/10 都在前 61 名。技能多数住在大仓库里（hyperframes 一个仓库 9 个技能、mattpocock/skills 39 个），GitHub 趋势页看不出单个技能，所以这个来源补的是 [GitHub 趋势榜](../github-trending/RESULT.md) 的盲区。

页面结构和使用条件由 agy 摸清（[调研](../github-trending/skills-sh/skills-sh.md)），Claude 复核：页面服务端渲染、内嵌 600 条 `initialSkills`；robots.txt 允许页面、禁止 `/api/`；`/api/v1` 要 Vercel 令牌。每天只取一次页面。

## 改动与过程

- agy 按 [TASK](TASK.md) 实现 `-SkillsTrending`（low 失败一次，medium 通过，共约 4.6 分钟；验收脚本 [accept.ps1](accept.ps1) 由主导写）。按来源仓库去重，标题带「+k more」，`Project` 在来源是 `owner/repo` 时指向 GitHub。
- Codex 独立审查（[review](review-codex/review.md)，56 秒）：测试没覆盖转义；整页无有效行时会写空分片；真实页面若把数组拆进多个 `push` 块，手写扫描器会失败。前两条已修（加转义用例：名字里含引号、反斜杠、方括号和汉字，且放在第一条，扫描错位会丢掉后面的行；无有效行时抛错、来源告警）。第三条记为局限：今天线上页面能解析，失败时只告警、不影响其他来源。
- 测试 17 项在 pwsh 7 和 5.1 下都通过；验收（两种 shell + 联网）通过。每日采样命令加上 `-SkillsTrending`。

## 实采

带 `-Interest agent,skill,claude,codex,mcp,research,review` 取 24 条：find-skills、agent-browser、hyperframes、grilling、frontend-design、impeccable 等都在。同时榜上有明显的跨账号刷量：beltsh、qu-skills、101-skills、bankai-skills、its-a-skill-issue、skills-shell、whytryharder 七个账号下都叫 `superpowers` 的仓库，都推 ai-video-generation 一类技能，各带 5–20 个。按仓库去重挡不住，合并后要人工跳过。

## 局限

- 解析依赖 Next.js 的序列化格式；改版或分块会让来源告警。
- 只有 24 小时安装量，没有描述、发布时间和变化量；入选后仍要去仓库核实。
- 刷量（见上）。如果以后噪声太大，可以按「同名仓库跨多个账号」加一条降权规则，先用几天分片看频率再定。

撤回：`git revert` 本次提交。
