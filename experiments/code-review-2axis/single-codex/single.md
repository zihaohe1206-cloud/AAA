# 代码审查

- **高** `tools/read-douyin.ps1:83` — `Copy-Item ... ([Environment]::GetFolderPath('Desktop')) -Force` 越过 `-OutDir` 和临时目录的写入边界，还会覆盖桌面同名文件。
- **高** `tools/dispatch.ps1:90` — `$Check -split '[\s''"]+'` 把引号内的文件名按空格拆开。验收仍按完整路径执行，但这些文件未记哈希，改动后可以照常通过。
- **高** `tools/dispatch.ps1:140` — `$tail` 直接插进固定三反引号围栏。验收输出中同样的围栏可以提前闭合代码块，使后续不可信文本出现在块外。
- **高** `tools/read-douyin.ps1:20–23` — 缺依赖就执行 `npm ci --prefix $pkg`，向项目的 `tools/douyin/node_modules` 写入。补丁也没提供清单或锁文件，干净环境无法按注释恢复依赖。
- **中** `tools/codex-quota.ps1:38–41` — `$has5h` 用 `-le 10080`，周窗口却按 `-ge 10080` 判定。只有恰好 10080 分钟的周窗口时，5 小时门槛仍会通过缺窗检查。
- **中** `tools/read-douyin.ps1:64–65` — 仅凭 `$r.data.result.caption` 就接受结果，早于跳转检查，也未核对最终域名或帖子 ID。跳到另一帖时可能误报成功，有效的无正文图帖则会被判失败。
- **中** `tools/read-douyin.ps1:81` — 文件名只从 `/(note|video)/(\d+)` 取 ID，`jingxuan?modal_id=` 回退成功后却用随机会话名保存，同一帖反复运行会产生多份 JSON。
- **中** `tools/douyin/extract.js:18,29` — 全页 `document.querySelector('[data-e2e=user-info]')` 优先于弹层昵称，可取到背景作者。`includes('aweme-images')` 仅凭 URL 子串筛图，会丢掉其他路径的正文图。
- **中** `tools/dispatch.ps1:13` — 注释里的「验收被改」违反 ASCII 约束，使 `tools/test-discover.ps1:183` 的检查失败。
