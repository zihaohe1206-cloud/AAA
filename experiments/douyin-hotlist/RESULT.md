# 三条抖音热榜：21 个项目的取舍（2026-11-29）

用户给了三条抖音帖子（原文和本地已有清单见 [SOURCES](SOURCES.md)），要求挑出对本项目有用的，迭代升级或下载备用，下载前先核实本地没有。

## 核实

Codex（`-Web`，low）查 8 个、agy（low）查 9 个原作：[Codex 报告](codex-research/research-codex.md) · [agy 报告](agy-research/research-agy.md)。Claude 用 GitHub API 逐个复核存在性、星数、创建日期、许可证和当前 HEAD。两家给的仓库全部存在；agy 的星数多是区间或「数千」，已按 API 实数入账。Codex 自报 GitHub API 在沙箱里 TLS 失败，改读网页缓存，所以它写的「最近提交」是旧快照，以下 HEAD 以 API 为准。

| 项目 | 原作 | 去向 | 理由 |
| --- | --- | --- | --- |
| rea | morluto/rea | 本地已有 | 用户已下到桌面，另有 `~/.agents/skills/reverse-engineer-anything` |
| find-skills | vercel-labs/skills | 本地已有 | `~/.codex/skills`，11-24 已核对 |
| hyperframes / -cli / -registry | heygen-com/hyperframes | 本地已有 | Codex 插件，11-27 实测 |
| claude-mem | thedotmack/claude-mem | 不重下 | 11-28 已评估不采用 |
| agent-browser | vercel-labs/agent-browser | **试跑后采用为 read-douyin 的依赖** | 见下 |
| security-audit-skill | cloudflare/security-audit-skill @c1c8a8c1 | **下载备用、实跑** | 审出 3 个当天修掉的派活问题，[记录](../security-audit/RESULT.md) |
| hallmark | Nutlope/hallmark @04977e15（只取 skills/） | 下载备用、实跑，只参考 | sloplint 在日报上 41 条输出只有 3 条成立，营销页规则误报约 3/4，[记录](../hallmark-report/REPORT.md) |
| mattpocock/skills（grill-me 等） | @bbadaa63 | 下载备用 | agy 通读 39 个技能，挑出 writing-for-agents、retro、code-review 可试，[调研](skill-survey/skill-survey.md) |
| anthropics/skills | @e4bb5d96 | 下载备用 | frontend-design 可试；docx/pdf/xlsx/pptx/skill-creator 与 Claude 内置重复 |
| t3code、OpenMausBot、plannotator | — | 记录思路 | 都是给已登录 CLI agent 套界面，和 dispatch.ps1 重叠；plannotator 默认匿名统计 ping |
| openfilm、VoiceStudio、media-use | — | 搁置 | 视频/语音，有已测的替代；用户今晚不让跑本地模型 |
| ANR、nectarlink、design-mobile-apps、reddit-automation、instagram-agent-skill | — | 丢弃 | 与本项目无关，或来历不明、要商业 API |

下载的四个仓库在 `vendor/`（被 Git 忽略，约 29 MB），按上面的提交号 `git clone --depth 1` 后核对 `git rev-parse HEAD` 即可恢复。

## agent-browser → tools/read-douyin.ps1

NEXT 的已知缺口里写着「抖音要 cookie」。今天先用应用内置浏览器证实：不登录、关掉登录弹窗就能读到图文帖正文（同日另一会话也独立发现了这点，并找到了音频地址）。问题变成命令行 agent 能不能自己读。

- Codex 沙箱（low → medium，共约 11 分钟）：已装的 Edge/Chrome 起不来（CDP 连接关闭，连空白页都超时）。升档后它下了 Chrome Headless Shell，并把 User-Agent 设成 Googlebot，拿到抖音给搜索引擎的版本，验收通过；它还发现同一 UA 的普通 HTTP 请求就能拿到正文。**冒充搜索爬虫等于绕过站点的访问控制，本项目不采用这条路**，已写进 METHOD 的派活注意事项。顺带它下了 115 MB 便携 pwsh 和 128 MB 浏览器压缩包，收尾已清理。
- Claude 普通 shell，本机 Chrome、浏览器自带的 `HeadlessChrome` UA：图文直接读到。写成 [read-douyin.ps1](../../tools/read-douyin.ps1) + [extract.js](../../tools/douyin/extract.js)，正文规则是「详情容器里不含控件、不在评论/作者卡/相关推荐里的最长 span」，视频弹窗页直接取 `video-desc`。
- 实测 9 次（图文 4、视频直链 4、短链 2，部分重复）：初版直链视频 1/3（被跳到精选页），加「第二次改走 `jingxuan?modal_id=`」后 3/3；其余全过；5–27 秒/条；Windows PowerShell 5.1 也能跑（修了 5.1 把原生 stderr 当终止错误的问题）。
- 冒烟：Claude 通过；agy 两次失败（沙箱里 MSIX pwsh 起不来；改用 powershell.exe 后 shell 看不到工作目录外的脚本）；Codex 沙箱起不动正常 Chrome，未测。所以它目前是 Claude 主会话专用。
- 局限：只取文字和图片地址；视频画面里的字要截帧（今天第二条帖子的十项名单只在画面里，是在内置浏览器里逐帧读的）；图片地址带签名会过期；抖音改版会让提取规则失效。

撤回：删 `tools/read-douyin.ps1`、`tools/douyin/`，从 CATALOG、DEPENDENCIES 删对应行。
