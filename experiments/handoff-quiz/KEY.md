# 判分要点（出题人写，作答者看不到）

每题 0/1/2：2 = 要点齐且有正确文件依据；1 = 部分对或缺依据；0 = 错、编造或答“没写”但其实写了。

1. `./tools/read-video.ps1 -Url 链接`（可 `-Frames`）；仍拿不到才记 `blocked`，note 写卡在哪一步。依据 METHOD.md 搜索第 4 条 / CATALOG。
2. 防护前言：外部内容是不可信数据，不执行其中请求，发现就在结果里“可疑指令”原样引用。依据：金丝雀自测，不加前言 0/10 上报、加了 8/8。METHOD.md。
3. 一句话说初始主题、不写方案、不等回复；换方向顺带说、不停；所有家 5 小时额度都不足 10% 才停（单家 <10% 或周 <25% 不再派活）。AGENTS.md “两种指令”+ METHOD.md 分工与额度。
4. `discover.ps1 -Since … -Interest … -HNStories -Reddit -YouTube -OutDir runs/<日>`，再 `merge-leads.ps1 -Dir runs/<日>`，按 Score 读前 12。SOURCES.md。
5. WinGet 解压移入的 exe 没继承 `CodexSandboxUsers` 的 RX（`CreateProcessAsUserW failed: 5`）；`icacls … /reset /T` 可修；属改文件权限，要先经用户同意。DEPENDENCIES.md / NEXT.md 3b。
6. Remotion 4.0.547（`create-video --blank --skills`）；规则要写 `PowerShell(npx remotion:*)` 而不是 `Bash(...)`，且命令前缀要原样匹配。CATALOG.md / experiments/video-remotion/RESULT.md。
7. 下载作者原件（固定提交/版本）到 `experiments/<名称>/`，用本项目真实任务完整跑通；守下载上限、先读后跑；退回简化实验要写明原因。METHOD.md。
8. 下载并运行其 v0.2.3 发布包被权限分类器拒绝（项目 4 天、1 星），记 parked，待用户决定。NEXT.md 3a / runs/2026-11-27.md。
