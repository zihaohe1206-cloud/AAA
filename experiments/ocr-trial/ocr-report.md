# 补丁审查

模式：委托模式。OCR 在读取仓库规则前退出。下列是宿主按提交、SPEC.md 和委托技能的评论格式完成的静态审查。核对的 5 个文件来自 Git，OCR 未返回纳入清单或规则。

人工覆盖：`total_files=5`，`reviewed_files=5`，`skipped_files=0`，`coverage_rate=100%`。

| path | status | 审查 |
|---|---|---|
| tools/codex-quota.ps1 | modified | reviewed |
| tools/dispatch.ps1 | modified | reviewed |
| tools/douyin/extract.js | added | reviewed |
| tools/read-douyin.ps1 | added | reviewed |
| tools/test-discover.ps1 | modified | reviewed |

## High

| path | start_line | end_line | category | severity | content |
|---|---:|---:|---|---|---|
| tools/codex-quota.ps1 | 38 | 40 | bug | high | 10080 分钟的周窗口也被算作 5 小时窗口，随后却只接受周门槛检查。仅有周窗口且周额度充足时，传入正数 Min5h 仍会通过。存在性检查应和第 43 行使用同一窗口边界。 |
| tools/dispatch.ps1 | 90 | 95 | security | high | 对 Check 按空白和引号切分会把一项带空格的引用路径拆成多个片段，导致该文件没有基准哈希。此类文件修改后不会触发 check-tampered。应按实际 PowerShell 参数识别文件，并明确处理无法解析的引用。 |
| tools/dispatch.ps1 | 139 | 140 | security | high | 固定三反引号围栏直接拼接验收输出。输出若含围栏结束行，剩余内容会出现在不可信数据块之外。应按内容选取不会冲突的定界符或使用可逆转义。 |
| tools/read-douyin.ps1 | 20 | 23 | bug | high | 两个提交均无 tools/douyin 的包清单或锁文件，干净检出时 npm ci 无法恢复依赖，读取在启动浏览器前失败。运行中自动安装还会向工具目录写入依赖，超出允许的写入范围。应交付可恢复的固定依赖，并将安装移出读取流程。 |
| tools/read-douyin.ps1 | 83 | 83 | bug | high | 指定 OutDir 会额外把结果强制复制到桌面，已有同名 JSON 可被覆盖。按需求应只写 OutDir。 |

## Medium

| path | start_line | end_line | category | severity | content |
|---|---:|---:|---|---|---|
| tools/dispatch.ps1 | 13 | 13 | test | medium | 新增中文注释使脚本违反 test-discover.ps1 第 183–185 行的 ASCII 检查。实际扫描读到了该行的非 ASCII 字节。 |
| tools/douyin/extract.js | 18 | 18 | bug | medium | 全局 user-info 优先于详情根节点里的昵称。背景 feed 和详情弹层同时存在且归属不同作者时，结果可以拿到背景作者。应从当前帖子详情定位作者。 |
| tools/read-douyin.ps1 | 64 | 64 | bug | medium | 只有正文非空才接受提取结果。详情已经渲染但没有正文的帖子即使有标题、作者和图片，也会一直重试并报失败。应使用详情就绪及帖子身份作为成功条件。 |
| tools/read-douyin.ps1 | 81 | 82 | bug | medium | 回退路径使用 jingxuan?modal_id=，文件名逻辑却只从 /note/ 或 /video/ 取 ID。成功回退的帖子会用随机会话名写 JSON，导致同帖反复生成不同文件。 |

## 行为变化

- Codex 派活可显式启用实时搜索和 workspace-write 网络。开关只在 Codex 分支使用。见 tools/dispatch.ps1 第 68–79 行。
- agy 派活之前，额度结果须同时包含 Five Hour 和 Weekly。原先有一行可用且未低于门槛就可能继续。见 tools/dispatch.ps1 第 50–59 行。
- 新增抖音读取入口及浏览器内提取器，并把读取脚本加入 ASCII 检查名单。见 tools/read-douyin.ps1 第 10–16 行、tools/douyin/extract.js 第 4–7 行及 tools/test-discover.ps1 第 183–185 行。
