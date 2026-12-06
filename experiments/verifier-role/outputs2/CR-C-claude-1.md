1. 结果表 Standards 行「81 s」| 用时与原始记录不符。notes.md 也写了 81 秒，说明这个错数被照抄了，而 notes.md 里「已对照原始数据核对过」的说法并不成立 | dispatch-standards-codex.jsonl："seconds":61.0
2. 结果表 单次（agy）行「118 s」| 用时与原始记录不符，notes.md 写的「118 秒」同样是错的 | dispatch-single-agy.jsonl："seconds":128.0
3. 结果表 Spec（agy）行「中 / 中 / 中」和「弹窗回退后按随机名存 JSON」| 这一行的埋点检出和真实问题没有任何报告可以核对。目录里没有 Spec 轴的输出 spec.md，只有一条用时记录。「四份都 3/3」对 Spec 轴来说没有依据 | 目录里只有 single-agy.md、single-codex.md、standards-codex.md；P-spec.md 要求写到 spec.md
4. 结论「今天两家单审的并集覆盖了全部真实问题」，以及「两轴合计找到 2 条真实问题」| 第 3 条说过 Spec 的报告不在目录里，所以「两轴合计 2 条」只能核到 Standards 那 1 条。另外，「据此修的问题」里的「失败时图片数不再是 1」在三份现存报告里都找不到对应发现。可见当天还修了审查没发现的问题，「覆盖全部」的说法不成立，或者至少不是「据此」修的 | single-agy.md、single-codex.md、standards-codex.md 都没提到图片数
5. 「Standards 轴另有十来条异味判断」| 说多了。Judgment calls 部分点名的异味实例大约 6 处：Duplicated Code、Primitive Obsession、Divergent Change、Mysterious Name ×2、Message Chains | standards-codex.md「Judgment calls」
6. 「两轴合计找到 2 条真实问题」把 Standards 轴算成只有 1 条（分词漏检）| 计分标准前后不一致。Standards 报告的硬违规里有「npm ci 自动安装 / 无锁文件」，single-codex.md 也有同一条（read-douyin.ps1:20–23 的 npm ci，无清单或锁文件）。这一条在两边都没被算作真实问题，可「据此修的问题」里又修了 `npm ci`，只是修法是不中断的包装。哪些算真实问题、哪些不算，文中没交代标准 | standards-codex.md 的 read-douyin 第二条；single-codex.md 第 4 条
7. notes.md「结论与预注册规则一致」，RESULT 也说按预注册做了 | 目录里找不到任何预注册文件，P-*.md 只是派活提示词。判定规则和「真实问题经核实」的核实方式都没法验证 | 目录文件列表

问题数：7