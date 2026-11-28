# 任务：实现用户反馈回流（tools/feedback.ps1 + merge-leads.ps1 的 Feedback 项）

工作目录是仓库根 C:\Users\18316\Desktop\AAA。先读 AGENTS.md「写脚本和命令的两个坑」，再读 tools/merge-leads.ps1、tools/lead-key.ps1 和验收测试 tools/test-feedback.ps1。

**验收测试 tools/test-feedback.ps1 是主导写好的规格，不要修改它。** 你的实现要让它在 Windows PowerShell 5.1 下全部通过：`powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-feedback.ps1`（你的沙箱起不了 pwsh，主导会在 pwsh 7 下另跑）。也要让现有的 `powershell -NoProfile -ExecutionPolicy Bypass -File tools/test-discover.ps1` 继续通过。

## 要做的

1. 新建 `tools/feedback.ps1`（只写 ASCII；中文用 `\uXXXX` 或码点拼）。头部注释写用法：
   - `-Url <链接> -Verdict useful|unwanted [-Source <来源名[]>] [-Note <文字>] [-Path <jsonl>] [-Runs <目录>] [-Date yyyy-MM-dd]`：向 `-Path`（默认仓库根 `feedback.jsonl`）追加一行 UTF-8 无 BOM JSON：`{date,key,url,verdict,sources,note}`。key 用 lead-key.ps1 的 `Get-LeadKey`。`-Date` 默认悉尼当天（`AUS Eastern Standard Time`）。不给 `-Source` 时，到 `-Runs`（默认仓库 `runs/`）下按修改时间从新到旧找 `*/merged.json`，取第一个含同 key 的行的 `Sources`；找不到就是空数组。
   - `-Summary [-Path]`：每个来源一行对象 `source, useful, unwanted, adj`。同一 key 只算最后一条（用户改主意以最后为准），一行有几个来源就给每个来源各记一次。`adj = clamp(useful - unwanted, -3, 3)`。
2. 改 `tools/merge-leads.ps1`：加参数 `-Feedback`（默认仓库根 `feedback.jsonl`，空字符串关闭，文件不存在等于没有反馈）。每行加 `Feedback` 属性：该行所有 Sources 的来源 adj 之和，再 clamp 到 -3..3；若该行任一身份 key 的最后一条反馈是 unwanted，`Feedback = -10`。`Score += Feedback`，排序规则不变（新在前、Score、时间）。`Feedback` 也写进 merged.json。在头部注释说明这一项和依据（2026-11-29 personal agent 改造：用户对日报条目的显式反馈回流到排序，仿 Linger Dreaming 但只用显式反馈）。
3. 不要改 `tools/test-discover.ps1`（它在验收命令里，被改会判为篡改）；它的 ASCII 名单由主导补。

## 不要做

- 不改 test-feedback.ps1，不改其他脚本的行为。
- 不提交 git（主导验收后提交）。不装任何依赖，不联网。

完成后在当前目录写 `experiments/personal-agent/build/feedback-codex.md`：改了哪些文件、5.1 下两个测试的输出末行、你认为的局限。
