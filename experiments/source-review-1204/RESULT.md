# 三个榜单来源复评（2026-12-04）

NEXT 第 3 条：11 月 29 日给「只在 skills.sh 出现」的条目减 4 分（[记录](../triage-1129/RESULT.md)），说好攒满 3 天分片后再评 GitHub 趋势、Trendshift、skills.sh。

## 做法

- 先搜了外部做法：CMU 的 ICSE 2026 论文 [Six Million (Suspected) Fake Stars on GitHub](https://arxiv.org/abs/2412.13459) 指出，2024 年起刷星活动多了两个数量级，刷星的推广效果只维持不到两个月，AI 是加密货币以外最大的受益领域。这正是榜单来源的风险：星数和安装量都能刷。
- 样本：从 12 月 1、2、4 日的 `merged.json` 里取账本没见过、而且只被一个来源看到的条目。GitHub 趋势、Trendshift、skills.sh 各抽 8 条，Show HN 抽 8 条做对照，共 32 条，种子 1204（[抽样结果](key.json)）。只看单一来源的条目，得分才能算到这个来源头上。
- 盲评：标题里的「Show HN:」前缀和「[N installs]」这类标记都去掉，打乱顺序（[提示词](prompt.md)）。agy（low，230 秒，5 小时额度用了约 1%）和 Claude（Opus 5.5 low，122 秒，34 轮，0.51 美元）各自打开原作，按严标准打 0/1/2 分。
- 计分：`python3 experiments/source-review-1204/score.py`。

## 结果

| 来源 | 条数 | agy 均分 / 2 分 / 0 分 | Claude 均分 / 2 分 / 0 分 |
| --- | ---: | --- | --- |
| GitHub 趋势 | 8 | 0.50 / 2 / 6 | 0.75 / 2 / 4 |
| Trendshift | 8 | 0.38 / 0 / 5 | 0.25 / 0 / 6 |
| skills.sh 趋势 | 8 | 0.25 / 0 / 6 | 0.38 / 0 / 5 |
| Show HN（对照） | 8 | 0.50 / 0 / 4 | 0.25 / 0 / 6 |

两家完全一致 26/32，相反意见（一家 0 分、一家 2 分）0 条。两家都给 2 分的只有 2 条，都来自 GitHub 趋势：`obsidianmd/obsidian-skills`（已记账，搁置）和 `n8n-io/nod`（12 月 4 日已读过）。

## 结论

- 在严标准下，四个来源只出现一次的条目都很弱，均分在 0.25 到 0.75 之间。差别最多 2 条，样本只有 8 条，算不上显著。按[决策方法](../../METHOD.md)，证据不够就不改排序：`merge-leads.ps1` 的权重不动，skills.sh 的减 4 保留。
- skills.sh 不再是全 0：两家都给 1 分的是官方组织发布的技能（`remotion-dev/skills`、`google/agents-cli`）。11 月 29 日那批 0 分全是镜像和云 API 推广，这类条目减分后已经排不到前面。目前没有证据要把减分改成只针对非官方组织，留到以后出现被误压的官方技能再说。
- GitHub 趋势是三个榜单里唯一出过 2 分的，保留不减。
- 局限：去掉标记后，标题格式（`名称 (仓库)`、`owner/repo: 描述`）仍能看出来源类别，盲评只是部分盲。样本只包含单一来源的条目，不代表前 12 的质量。前 12 的质量由 12 月 4 日起的 LLM 粗分（`triaged.json`）决定，另见 [triage-hardening](../triage-hardening/RESULT.md)。

## 顺带修复：agy 额度偶发读不到

第一次派 agy 时，dispatch 报 `quota-stop`，但直接读额度是 5 小时 100%、周 71%。复现：三路并发读 `agy -p /usage`，重复 3 轮，9 次里失败 2 次，错误是 `Eligibility check failed: Post ".../v1internal:loadCodeAssist": EOF`，这是 agy 自己的网络问题。

改动：`tools/dispatch.ps1` 的 `Get-AgyUsage` 读不到时间隔 2 秒再试，最多再试 2 次；一直读不到，仍然按读不到停手。`tools/test-dispatch.ps1` 的假 agy 加了两种模式：`usageflaky` 第一次读失败、之后成功，应正常派出；`usagedown` 一直失败，应退出 2。test-dispatch 在 Mac pwsh 下 25/25 通过。把重试改回 1 次后 `usageflaky` 失败（变异测试）。Windows 的 `.cmd` 假 agy 同样加了这两种模式，但未在 Windows 上跑，已并入 NEXT 第 12 条。当时以为 `quota.ps1` 只用于盘点，没有加重试；其实心跳也靠它挑 agent，同日晚已补上（见文末「续」）。

撤回：revert 本次提交。

续（同日晚）：派活调用本身也碰到一次资格检查 EOF（0 token），`dispatch.ps1` 改为只在输出含 `Eligibility check failed` 时重试 2 次。心跳靠 `quota.ps1` 挑 agent，所以 `quota.ps1` 读 agy 额度也改为最多试 3 次。test-dispatch 28/28，两处都做了变异测试（改回只试 1 次，对应的测试失败）。

## 第二轮（同日晚）：12 月 4 日新接的宽采来源

做法和第一轮相同：从 12 月 4 日 `merged.json` 里取账本没见过、只被一个来源看到的条目，Feeds、HN Broad、Reddit 各抽 8 条，Show HN 抽 8 条做对照，种子 12042，并排除第一轮已经抽过的条目（[key](broad/key.json)）。agy 用了 224 秒，5 小时额度约 1.7%；Claude 用了 52 秒、14 轮、0.27 美元。计分：`python3 experiments/source-review-1204/score.py broad`。

| 来源 | 条数 | agy 均分 / 2 分 / 0 分 | Claude 均分 / 2 分 / 0 分 |
| --- | ---: | --- | --- |
| Feeds | 8 | 0.62 / 2 / 5 | 0.62 / 2 / 5 |
| HN Broad | 8 | 0.25 / 1 / 7 | 0.12 / 0 / 7 |
| Reddit | 8 | 0.62 / 0 / 3 | 0.00 / 0 / 8 |
| Show HN（对照） | 8 | 0.50 / 1 / 5 | 0.25 / 0 / 6 |

两家完全一致 22/32，相反意见 0 条。

- **Feeds**：两家都给 2 分的是 Antigravity CLI 1.5.23 和 Codex rust-v0.174.0 的发布说明，正是本项目在用的工具。均分并列最高。
- **HN Broad**：两家都有 7/8 条是 0 分，是这一轮最弱的来源。它一天带来 60 条，会占用 LLM 粗分的名额和 token。只有一天、8 条的数据还不够改，等攒满 3 天后用同样的方法复评，那时再决定要不要限量。
- **Reddit**：Claude 的 WebFetch 打不开 Reddit，8 条都写着「reddit 无法抓取」，按严标准给了 0 分；agy 能读，给了 5 条 1 分。所以这一栏的分歧来自访问能力，不是质量。**派活规则：要读 Reddit 原帖的核实任务交给 agy，不要交给 Claude。**
