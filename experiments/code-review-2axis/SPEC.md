# 需求（2026-11-29 本轮要做的改动）

1. `tools/dispatch.ps1` 加 `-Web` 开关：只对 codex 生效，打开实时网页搜索（`--search`）和 workspace-write 沙箱网络（`sandbox_workspace_write.network_access=true`）；agy、claude 不受影响。
2. `tools/dispatch.ps1` 验收防篡改：派活前给 `-Check` 文本里点名、且已存在于 `-Dir` 的文件记 SHA-256；子 agent 跑完后若任何一个变了，本次判 `check-tampered`、记日志、退出码 3、不升档重试。
3. `tools/dispatch.ps1` 升档重试时，把上一次验收失败的输出作为不可信数据（代码块围起、明确标注）放进提示词，并要求不要改验收和它点名的文件。
4. 额度保护：`tools/codex-quota.ps1` 在设了 5 小时或周门槛、而回复里缺对应窗口时报错（不当作“够”）；判定以 `windowDurationMins >= 10080` 为周窗口，其余为 5 小时窗口。`tools/dispatch.ps1` 的 agy 检查要求 Five Hour 和 Weekly 两行都在。
5. 新增 `tools/read-douyin.ps1` + `tools/douyin/extract.js`：输入抖音 URL（只接受 https 且主机为 douyin.com 或其子域），用本机 Chrome/Edge 无头打开、每帖新建临时配置、用浏览器自己的 User-Agent、不导入 cookie；输出标题、作者、正文、图片地址；给了 `-OutDir` 就在其中按帖子 ID 写 JSON。只写 `-OutDir` 和系统临时目录，不写别处。直链视频被跳转时第二次改走 `jingxuan?modal_id=`。Windows PowerShell 5.1 和 7 都要能跑。
6. `tools/test-discover.ps1` 的 5.1 ASCII 检查名单加入 `read-douyin.ps1`。
