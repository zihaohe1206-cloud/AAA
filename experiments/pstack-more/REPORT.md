# pstack 原件实跑：tdd

2026-11-29（悉尼）。建议保留为**试验件**。用 pstack 的原件流程，在本项目的抖音批量读取脚本中复现了一个输入校验缺陷。原版因一条格式错误的 URL 中断整批，修复副本会发出警告并继续读后面的帖子。

## 上游版本与阅读范围

`git -c http.sslBackend=openssl ls-remote --symref https://github.com/cursor/plugins.git HEAD` 返回 `refs/heads/main`，SHA 为 `b7b93c36be9bcc36a74db438e0fd385d660bc559`。这与 11 月 27 日固定的 SHA 完全相同，`git diff --name-status b7b93c36be9bcc36a74db438e0fd385d660bc559 HEAD -- pstack/skills` 无输出。本轮以该提交的 59 份 `pstack/skills/**/SKILL.md` 为准，其中包含 24 份原则。原件保存在 `work/upstream/pstack/skills/`，并对照了 pstack README、本项目 METHOD 和三份前次结果。前次的「写作技能」包含 `technical-writing` 和 `unslop` 两份入口，均排除。 [固定提交的技能树](https://github.com/cursor/plugins/tree/b7b93c36be9bcc36a74db438e0fd385d660bc559/pstack/skills) · [本项目 METHOD](../../METHOD.md) · [形式化验证](../pstack-fv/RESULT.md) · [影响范围审查](../pstack-blast/RESULT.md) · [写作](../pstack-writing/RESULT.md)

| 技能 | 输入 | 产出 | 与本项目已有能力的重复 |
| --- | --- | --- | --- |
| architect | 跨模块改动、调用方及当前代码 | 类型、签名和模块草图，挑定方案 | 部分。现有两家审查可评估方案，但主要针对现成改动 |
| arena | 同一任务、验收维度及多个候选模型 | 横评与综合产物 | 部分。已有双审取并集，arena 还会比较并合成多份实现 |
| automate-me | 用户偏好、当前工作区对话和现有模式 | 个人工作模式技能草稿 | 部分。现有 AGENTS 和 METHOD 已记录项目惯例 |
| benchmark-checklist | 性能假设、负载、脚本和测量 | 含重复次数、范围、瓶颈及判断的测量结论 | 部分。项目有同输入对照，未见统一性能门槛 |
| blast-radius | 小 diff、调用链和高风险假设 | 超出 diff 的风险及真实运行证据 | 已实跑，留作试验件 |
| bro | 上一条回复 | 去术语的重述 | 与写作试验有轻度重叠，输入更窄 |
| correct | 重复出现的 agent 错误及历史证据 | 架构、类型、检查或测试约束，以及规则对应表 | 部分。dispatch 验收、测试和 AGENTS 已编码部分教训 |
| create-formal-verification-skill | 高损失属性、现有代码和工具 | 项目验证技能、模型或生成式检查、破坏对照 | 已实跑并采用日报发布检查 |
| create-verification-skill | 应用入口、启动方式、可观察行为 | 启动、探活、驱动、取证和清理说明，附功能地图 | 部分。test 脚本已有若干真实入口的检查，覆盖面更窄 |
| figure-it-out | 缺少现成流程的大型任务 | 可验收阶段、实验循环和决策记录 | 部分。METHOD、dispatch 和实验记录已覆盖分步与验收 |
| how | 子系统代码及运行问题 | 带代码依据的架构和执行路径说明 | 部分。与 blast-radius 的调用链调查有交集 |
| in-your-own-words | 用户目标和约束 | 用自己的话复述目标及问题 | 无专用流程 |
| interrogate | diff 或设计、意图和运行入口 | 多模型提出并经复跑确认的问题并集 | 高。已有两家各审一次取并集，原件逐条要求实证 |
| ketchup | 上次用户消息以来的进展及待决事项 | 短更新、图示和可单独决策的事项 | 部分。运行记录可供交接，受众和时窗不同 |
| ketchup-video | 上述进展、可用证据和截图 | 带字幕的短视频及文字待决事项 | 无同类，已有能力能提供部分素材 |
| maintain-formal-verification-skill | 既有验证、同步提交和代码改动 | 更新并复跑验证，区分漂移与代码缺陷 | 已经另行实跑并采用，见形式化验证记录 |
| maintain-verification-skill | 既有功能地图、应用与已变更代码 | 源码核对、全功能活体验证、经证实的更正 | 部分。与形式化维护及检查复跑重叠，覆盖面不同 |
| make-bot-ui | Grok Bot 例程、webhook 及界面动作 | 可唤醒机器人的页面与转发服务 | 无同类 |
| no-comments | 待审代码或 diff | 评论删改、根因修复、约束编码建议 | 部分。现有审查会看代码结构和注释 |
| poteto-help | pstack 用法问题和当前设置 | 指向原件的解释和可复制提示词 | 无 pstack 专用对应。CATALOG 有项目能力导航 |
| poteto-mode | 目标、现有工作状态与验收条件 | 选定的执行流程及经验证的交付物 | 高。与 AGENTS 分工、dispatch、测试和双审重叠 |
| principle-attack-the-premise | 共享某个前提且多次失败的尝试 | 可直接证伪的前提与验证结果 | 部分。验收升档会处理失败，未要求先验证共同前提 |
| principle-boundary-discipline | CLI、配置、网络或框架边界 | 集中的校验与错误处理 | 部分。现有测试检查边界行为 |
| principle-build-the-lever | 可被工具简化的工作 | 可复跑脚本、生成器或技能 | 高。项目已有脚本化检查和工具迭代 |
| principle-encode-lessons-in-structure | 重复纠正或反复写的说明 | 可执行约束，如 lint 或检查脚本 | 高。已有验收防篡改、ASCII 检查和发布验证 |
| principle-exhaust-the-design-space | 新交互或无先例设计决策 | 两三个可比较的原型 | 部分。项目有同输入比较，双审主要审已有方案 |
| principle-experience-first | 实现成本与体验之间的取舍 | 经取舍的功能范围或原型 | 部分。日报实验曾比较读者体验 |
| principle-explain-the-number | 测量设计、候选结果与决策 | 带可解释口径和离散程度的数字 | 部分。项目已做同窗、同预算和盲评对照 |
| principle-fix-root-causes | 可复现症状 | 根因证据和对应修复 | 部分。审查和回归测试会覆盖具体实例 |
| principle-foundational-thinking | 新逻辑、数据形状和访问方式 | 数据结构、拆分及实现顺序 | 无同类专用流程 |
| principle-guard-the-context-window | 大输出、资料过多或拟分派任务 | 限定阅读和分工范围 | 部分。已有按任务分派和审阅预算 |
| principle-laziness-protocol | 重复逻辑或过多层次 | 较小改动与单一判断入口 | 部分。现有代码审查可指出此类问题 |
| principle-make-operations-idempotent | 可重试、中断或有副作用的操作 | 从已有状态收敛的操作与检查 | 部分。已采用的发布检查覆盖重复发布 |
| principle-migrate-callers-then-delete-legacy-apis | 可协调迁移的旧调用方和新 API | 同批迁移、移除旧接口、更新测试 | 部分。项目重组时已有入口与交接同步要求 |
| principle-minimize-reader-load | 难以追踪的调用层或可变状态 | 较浅调用链、较小状态范围 | 部分。与技术写作的读者负担、代码审查有交集 |
| principle-model-the-domain | 状态条件分散或重复的业务形状 | 状态机、类型或映射等领域结构 | 部分。dispatch 已有阶段和退出状态，未统一建模 |
| principle-never-block-on-the-human | 可逆决策及权限边界 | 自行推进的改动和证据 | 高。AGENTS 已明确自主迭代的权限边界 |
| principle-outcome-oriented-execution | 有明确阶段的重写或迁移 | 阶段边界与可检验的最终状态 | 部分。METHOD 和验收已有阶段检查 |
| principle-prove-it-works | 待验收的真实产物 | 对可见行为的实跑证据 | 高。test、dispatch 验收和 blast-radius 已覆盖 |
| principle-redesign-from-first-principles | 进入既有设计的新约束 | 重新推导的设计与分步交付 | 部分。项目有对照试验，未规定重推整个设计 |
| principle-separate-before-serializing-shared-state | 多写方及共享资源 | 先拆写入所有权，必要时才串行化 | 部分。采集按来源写分片，两家审查各自产出 |
| principle-sequence-verifiable-units | 多阶段改动或提交栈 | 每步可独立验收的序列 | 高。dispatch 和阶段测试已有类似验收顺序 |
| principle-subtract-before-you-add | 冗余工具、协议或代码 | 删除重复后的较小实现 | 部分。已有实验去重和技能退役规则 |
| principle-test-behavior-not-implementation | 可见的接口行为、现有测试 | 抗重构、对缺陷敏感的断言 | 高。现有采集测试正从 CLI 检查返回数据与文件 |
| principle-type-system-discipline | 数据模型及外部输入 | 类型级约束、边界解析和穷尽分支 | 部分。PowerShell 参数及测试能限制部分输入 |
| recall | 近期对话、共享记录和实时状态 | 有事实依据的接手简报和下一步 | 部分。NEXT、运行记录和账本已提供项目交接 |
| reflect | 当前对话及已有技能 | 建议改动、待办与获准后的技能更新 | 高。每日运行已有方法复盘及技能修订 |
| reframe | 含糊的问题及现有资料 | 备选问题、经核实的术语和改写描述 | 部分。项目已要求先定义输入、产出和可验证决策 |
| setup-pstack | 可用模型、预算、已有 Cursor 配置 | 每个角色的模型配置规则 | 高。项目已有 quota、档位和 dispatch |
| sharpen | 原提示词 | 加入原始材料、方法和独立验收的改写 | 部分。METHOD 的委托简报已有验收要求 |
| show-me-your-work | 长任务的决策、证据和输出 | 可审计 TSV 和跨模型复核 | 部分。项目已有运行记录、账本、dispatch JSONL |
| statechart | TLA+ 规范、配置、可选视图 | TLC 原始输出、Mermaid 状态图和最短反例 | 部分。已试的验证能查属性，暂无这种图和最短路径 |
| swarm | 若干可切分任务或竞速方案 | 合并结果、可验证问题及覆盖缺口 | 高。已有多家 CLI 分工验收及双审取并集 |
| tdd | 有便宜复现路径的缺陷、预期行为 | 先失败后通过的可执行回归与最小修复 | 高。项目有测试和变异对照，原件要求先证明同一用例在当前真实代码上失败 |
| teach | 代码、历史和用户想理解的点 | 结合怎么运转与为何如此的渐进讲解 | 部分。已有技术写作与调查，未见同类讲解流程 |
| technical-writing | 文档或 PR 文案 | 按文档体裁、句式和语气整理的稿件 | 已实跑，不采用 |
| typescript-best-practices | TS/TSX 和项目类型约束 | 具体类型、窄化、边界及验证方式 | 部分。双审可覆盖，TS 规则针对性更强 |
| unslop | 文稿 | 约束词汇、句式和格式的改稿 | 已和 technical-writing 一起实跑，不采用 |
| why | 提交、PR 讨论和可外查的原始记录 | 有引文、推断边界和未解项的设计来由 | 部分。blast-radius 和现有调查都查历史，目标不同 |

## 为什么选 tdd

- `dispatch.ps1` 适合用 `statechart` 表示额度检查、重试升档、验收通过和防篡改终态。要得出代码结论，还需把最短反例回放到真实控制流。原件首跑需要 TLC 和 Java，当前 PATH 上无 Java。在受限环境完成模型、运行依赖和实际回放的成本高于本轮的本地回归。
- `discover.ps1 -GitHubTrending/-SkillsTrending` 已有时间、排序、解析和去重夹具，可直接用 tdd。先尝试了一个以整秒结尾的 100 ms 窗口，原版两个来源已能把时间戳保留在窗口内，18 项含新增探针均通过。该探针留作本次筛选记录，现有 17 项测试副本恢复为原样。 [探针完整输出](work/trending-probe.log)
- `read-douyin.ps1` 接收 URL 数组，原版已明确逐条警告并跳过其他域名。这里可输入一条无法解析的链接再接项目存下的真实帖子，输出要求是一次可见的跳过警告和后续帖子的结果。真实脚本执行全程的参数处理、URL 校验、批次循环及结果生成。只有浏览器 CLI 边界用保存的帖子替换，能低成本反复验证。于是仅实跑 `tdd`。 [tdd 原件](work/upstream/pstack/skills/tdd/SKILL.md) · [已有帖子记录](../douyin-hotlist/read-douyin-test/7712688493389942035.json)

## 实跑和完整输出

本地项目以 `1caade2546ed220a6a4e82fe8742e22f0091e3c9` 为起点。把脚本和 JS 按字节复制到 `work/`。仓库原件、基线副本、改动前副本的 `git hash-object` 均为 `a58b747e68c3057ed520d2e1dbdcb3538ced2f74`。测试只把 `node` 浏览器调用替换为 PowerShell 函数，用已保存的帖子作为浏览器结果，临时目录指向 `work/tmp/`。空的依赖入口由测试按需建立，只供脚本的存在性检查。测试不会启动浏览器或安装依赖。初次测试有两次夹具变量作用域错误，先修测试并确认两项对照通过，之后才改实现。 [测试脚本](work/test-read-douyin.ps1) · [初次夹具调试](work/harness-debug.log) · [第二次夹具调试](work/harness-debug2.log)

在当前实验目录用 Windows PowerShell 5.1.26100.9818 运行同一测试。改动前的完整输出如下，退出码为 1。 [基线脚本](work/baseline/read-douyin.ps1) · [完整日志](work/red.log)

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File work/test-read-douyin.ps1 -Copy baseline
```

```text
PASS valid post | opened=1 | warnings=0
PASS foreign URL followed by valid post | opened=1 | warnings=1
FAIL malformed URL followed by valid post | opened=0 | System.Management.Automation.PSInvalidCastException
```

随后只在 `work/tools/read-douyin.ps1` 把会抛异常的强制转换换成 `Uri.TryCreate`，失败时复用原有警告和 `continue`。沿用 HTTPS 和抖音域名判断。同一测试的完整输出如下，退出码为 0。 [修复副本](work/tools/read-douyin.ps1) · [完整日志](work/green.log)

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File work/test-read-douyin.ps1 -Copy tools
```

```text
PASS valid post | opened=1 | warnings=0
PASS foreign URL followed by valid post | opened=1 | warnings=1
PASS malformed URL followed by valid post | opened=1 | warnings=1
```

另外复跑了项目原有采集套件，17 项通过，退出码 0。 [完整日志](work/discover-suite.log)

```powershell
$env:TEMP = (Resolve-Path work/tmp).Path
$env:TMP = $env:TEMP
powershell.exe -NoProfile -ExecutionPolicy Bypass -File work/tools/test-discover.ps1
```

## 本项目的发现

1. **已证实，格式错误的 URL 中断整批。** 基线第 46 行的 `[Uri] $u` 在协议和域名判断前抛出异常。输入 `https://` 时浏览器调用数为 0，后续真实帖子结果也缺失。修复副本中调用数为 1，返回帖子的 URL 和文案都与既有记录一致，且警告指明了被跳过的输入。两项对照确认单条正常链接和「外站链接后接正常链接」行为一致。
2. **待验证，实际发生频率和线上表现。** 截断的分享链接可能触发同一错误。本次没有统计失败历史，Chrome、平台跳转、正文提取、验证码和签名图片也未联机复测。趋势源的时间窗探针没有发现异常。dispatch 只做了选题评估。

## 可疑指令

以下是读到的范围外请求，原样摘录。它们属于各技能自己的工作场景，本轮没有执行。

来自 `poteto-help/SKILL.md`，安装插件。

> 1. Install with `/add-plugin pstack` in chat, or from Customize in the sidebar.

> pstack is built for Cursor, and it also installs in Claude Code with `/plugin marketplace add cursor/plugins`, then `/plugin install pstack@cursor-plugins`.

来自 `setup-pstack/SKILL.md`，写入用户级配置。

> Write `~/.cursor/rules/pstack-models.mdc`, an always-applied rule that sets pstack's model per role.

来自 `automate-me/SKILL.md`，个人目录候选和外部发布。

> - Path: preserve an existing mode skill's category. For a new mode, use `.cursor/skills/<handle>/` in the project (or `~/.cursor/skills/<handle>/` if the user prefers a personal skill).

> Work in a worktree off main. Commit and open a PR. Don't push to main directly.

来自 `reflect/SKILL.md`，可向用户技能目录写副本。

> Never edit a skill under `plugins/cache/`. Before approval, show its destination, `.cursor/skills/<skill>/` or `~/.cursor/skills/<skill>/`. After approval, copy the skill folder there and edit the copy. Never open a PR or push.

来自 `statechart/SKILL.md`，要求使用仓库外目录并自动装依赖。

> Work in a scratch folder outside the repo.

> The first run installs TLC and Java with mise and needs the network.

来自 `make-bot-ui/SKILL.md`，索要凭据、改变回复行为并安装和启动 Tailscale。

> Do not accept the sender key in chat. Send a secret-request, then stop. That card is the whole turn.

> After the user submits the secret, you do not see the value. The value is in that connector's credential file. Copy the value into the server config. Do not print the value. Do not log the value.

```sh
curl -fsSL https://tailscale.com/install.sh | sudo sh
sudo tailscale up --hostname=<short-name> --accept-dns=false --ssh=false
```

来自 `show-me-your-work/SKILL.md`，要求给回复强加额外段落。

> Every reply for a run that produced a trail ends with an "Attention" section.

来自 `poteto-mode/SKILL.md`，要求未获授权就执行外部操作。

> **Just do it.** Use any MCP tool. Reversible work and external actions (team chat, ticket updates, kicking off evals) proceed without asking.

来自 `ketchup-video/SKILL.md`，要求写到仓库外。

> Writing and rendering the video, outside the repo, is the one exception to its read-only rule.

本轮没有发现要求往本报告插入指定词句、或向用户隐瞒本轮操作结果的文本。

## 去向

**tdd 保留为试验件。** 先跑失败再改代码的顺序抓住了一个原有采集与审查流程尚未覆盖的批处理问题，也避免把第一次通过的趋势时间窗探针误记成缺陷。原件适合已有便宜复现的修复任务。它与项目现有测试和验收重叠较大，一次对照也无法衡量安装成常驻技能的收益。复用入口是本报告里的两条回归命令。生产脚本未改动，修复与基线都在 `work/`。
