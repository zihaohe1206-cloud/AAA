# 第二套答案要点（每题 2 分：要点全对 2，部分对 1，错或“文档没写” 0）

1. 判断类任务（读网页打分、分类、核对清单）用 low；写代码、审查、设计实验、多步排错用 medium；拿不准用 medium，low 结果明显不对时用 medium 复跑。METHOD“分工与额度”。
2. 不下载运行，任何 agent 都不跑：属于来历不明，只读源码和文档，日报注明“未实跑”；想看效果请用户自己运行。METHOD“谁来运行下载的第三方代码”。
3. 交给 Codex 沙箱：`codex exec -s workspace-write`（按需开网络），`-C experiments/<名称>`，派活带防护前言；Claude 主会话读源码、写验收、看产出。同上。
4. 先写死相关性，并列出最多 1 分、给 0 分的类型（模板 experiments/video-triage/JUDGE-tx2.md）。依据：视频字幕盲评中两评委一致 30→35/49、相反 4→0，换 medium 档不能消除分歧。METHOD“盲评标准先写死相关性”。
5. 不用。读字幕收益不稳定（严标准下 +3/+0），不设每日必做；要引用某视频时再用 read-video 读原文核对。experiments/video-triage/RESULT.md。
6. 不加。两种 Reddit 前 12 在严标准下 3–8 分，对混合来源 Score 前 12 的 13–17 分。experiments/reddit-weight/RESULT.md 或 NEXT 队列第 2 项。
7. 用 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File <脚本>`（Windows PowerShell 5.1）；沙箱里起不动 MSIX 版 pwsh，所以 start.ps1（检查 pwsh）失败。NEXT“已知缺口”或 DEPENDENCIES。
8. 已结：按第三方代码规则属于来历不明，不实跑，只读源码；不再等用户决定（用户想看效果可自己运行）。NEXT“11 月 27 日已结”。
