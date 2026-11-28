# skills.sh 补丁审查

1. **高｜Flight 分块会丢掉整个来源**（`tools/discover.ps1:74–108`）。`$Html.IndexOf($marker)` 从整页取第一次匹配，可能撞上脚本外的同名文本。真实 Next.js 会把数据分到多个 `self.__next_f.push`，若数组或属性名跨块，扫描器会读到脚本边界或找不到标记。建议只提取这些脚本调用的 JSON 参数，用 `ConvertFrom-Json` 逐块解码并按顺序拼接类型 1 的文本，再解析含 `initialSkills` 的 Flight JSON 记录并读属性。此法可用 5.1 自带命令完成。单块标准编码里，现有分支能跳过三个反斜杠加引号、四个反斜杠和 Unicode 转义，字符串内的方括号也受 `$inString` 保护。 [Next.js 数据写入源码](https://github.com/vercel/next.js/blob/canary/packages/next/src/server/app-render/use-flight-response.tsx#L285-L293)

2. **中｜夹具漏测转义和截断**（`tools/test-discover.ps1:338–369`）。`name = 'web-skill [beta]'` 只有配对括号，并且断言只读 `skillId`。夹具没有触发转义引号、反斜杠或中文转义。建议加入手写 ASCII Flight 夹具，名称含领先的 `]`、引号、反斜杠和内层 `\u4e2d`，直接断言解码后的名称及其后记录。另加一例把转义序列拆到两个 push 中。现有排序与去重断言可继续使用。

3. **中｜无有效行时可能覆盖采集状态**（`tools/discover.ps1:110–113,277–298`）。如榜单变成 `[{"id":"x"}]`，解析通过但每行被跳过，首次采集会写出空分片并计为成功。建议在窗口和名额筛选前检查 `$bySource.Count`，为零就抛错，由现有来源级 catch 告警。

4. **低｜失败夹具未明确断言隔离**（`tools/test-discover.ps1:371–373`）。目前先过滤为 skills.sh 行，只检查空结果和告警。建议保留完整输出，断言同一次调用仍返回一个已知正常来源的预期行，并覆盖有标记但 JSON 损坏的输入。

补丁新增内容均为 ASCII。本次为静态审查。
