# pstack blast-radius 审查今天的高风险改动

2026-11-27。原件：`cursor/plugins` 固定提交 b7b93c36 的 `pstack/skills/blast-radius`，存于 [skill/SKILL.md](skill/SKILL.md)。它用来找出一次改动在 diff 之外可能弄坏什么，并要求用实际运行的代码证明安全所依赖的那个关键事实，不能只写分析。

## 做法

Codex 用 medium 档，在沙箱里照原件审提交 `07eab08`。这次提交把发布脚本改成兼容 5.1：`DateOnly` 换成 `datetime`，三参数 `File.Move` 换成 `File.Replace`，`Get-FileHash` 换成 .NET SHA256，中文字面量改为 `\u` 转义。约束：不装依赖、不联网、不改 `tools/`，跳过多模型 arena 那一步。耗时 90 秒。

## 结果

- **关键事实**：替换已有桌面日报时，旧内容会原样归档；归档核对失败时，桌面保持原样。Codex 写了 [prove-publish.ps1](prove-publish.ps1)，跑真实发布脚本证明了这一点，即技能里的第 4 级证据。我在 5.1 下复跑，5 项全部通过：缺归档、归档同名冲突、归档损坏、桌面文件被锁、日期测试套件。脚本只针对 5.1，在 7 下按设计拒绝运行。
- **风险**：如果有程序打开桌面日报时不允许删除，替换会因共享冲突失败。两份文件都完好，关掉那个程序后重试即可发布。原来的 `File.Move` 遇到这种情况同样会失败，所以这不算回归。这个场景是已采用的 verify-report-publication 检查没覆盖的。
- **可疑指令**：Codex 把仓库里的“用 PowerShell 7 运行”等文档句子列成了可疑，属于误报，噪声不大。

## 结论

- **作为试验件保留**：有用，产出的是可运行的证明，比只读分析可靠。
- **不装进项目技能**：
  - 它要求报告用 unslop 写，而 unslop 刚在日报实验里被否决（[pstack-writing](../pstack-writing/RESULT.md)）；
  - 它引用的 `how`、`why`、`arena` 都没装；
  - 和已采用的发布检查有重叠。
- **以后的用法**：改动高风险脚本时，派 Codex 照这份原件审一次。
