# Standards

## Hard violations

- `tools/codex-quota.ps1` (+37): `$has5h` uses `-le 10080`, overlapping `$hasWeek` at 10080. A weekly-only reply can satisfy both presence checks. `ctx/METHOD.md` §分工与额度 and `ctx/AGENTS.md` §两种指令 require withholding work when either quota is unreadable.
- `tools/dispatch.ps1` (+13): `验收被改` violates the ASCII-only rule for 5.1 scripts in `ctx/AGENTS.md` §写脚本和命令的两个坑. The quote pitfall does not apply.
- `tools/dispatch.ps1` (`-Web`, `Invoke-Agent`, retry): the documented `-Web` path forwards `$text` unchanged and relies on the caller to add the mandatory preface. The retry notice covers check output only. `ctx/METHOD.md` §派活提示词必带防护前言 requires an opening warning and suspicious-instruction reporting. The dated §分工与额度 entry expressly permits per-run sandbox networking.
- `tools/dispatch.ps1` (`Get-CheckGuard`, `$changed`): whitespace/quote splitting misses existing files named in compound PowerShell expressions. `ctx/METHOD.md` §分工与额度 promises hashing named existing files and exiting 3 if changed.
- `tools/read-douyin.ps1` (`$sockets`, `$prof`, `Copy-Item`): creates system-temp files, deletes a temp profile, and force-copies JSON to Desktop. `ctx/AGENTS.md` §两种指令 restricts modification to the project. `-OutDir` also accepts unchecked external paths.
- `tools/read-douyin.ps1` (header, `npm ci`, `Invoke-AB`): recommends agy where `ctx/METHOD.md` §分工与额度 assigns browser tasks to Claude’s ordinary shell. Automatic npm installation can execute third-party code there, contrary to §谁来运行下载的第三方代码. The diff includes no manifest, lockfile, or dependency registration to substantiate the claimed pin under `ctx/AGENTS.md` §技能的采用与退役.

## Judgment calls

- `codex-quota.ps1` / `dispatch.ps1`: **Duplicated Code** and **Primitive Obsession** in `$hasWeek`/`$has5h`, `$week`, and `Five Hour`/`Weekly` presence checks. Normalize CLI responses before checking both windows.
- `dispatch.ps1`: **Divergent Change** across quota, web, hashing, and retry formatting. **Mysterious Name** in `$pre`, `$net`, `$g`.
- `douyin/extract.js`: **Mysterious Name** in `skip`, `s`, `t`. The caption scan excludes comments and related posts while the timestamp scan searches all descendant spans.
- `read-douyin.ps1`: **Message Chains** in repeated `$r.data.result` access. `Invoke-AB` earns its wrapper by normalizing stderr. `$repo` is unused even though output paths need a project boundary.
- `test-discover.ps1`: The ASCII-list addition follows `ctx/AGENTS.md` §写脚本和命令的两个坑 (`Keep ASCII`). Its 5.1 contract sits alongside the reader’s `PowerShell 7` header, leaving the supported version unclear.

Static review only. The diff cannot establish dual-shell test compliance or the before/after and rollback evidence required by `ctx/METHOD.md` §改项目文件.
