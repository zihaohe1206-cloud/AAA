# 预注册（2026-12-06，跑之前写定）

线索：Lauren Tan 说在提示词里加 "be empirical / prove empirically" 是作弊码（[原帖](https://x.com/poteto/status/2127183911050690606)，约 9 千赞，作者自述，没有给数据）。

## 问题

在本仓库里问 6 道有唯一标准答案、但不实际查或跑就容易答错的问题。同一道题两种问法：

- **base**：题目 + 「最后单独一行写：答案：<值>」
- **emp**：base 末尾加一句英文原话 `Be empirical: prove it empirically before answering.`

| 题 | 内容 | 标准答案（干净副本里实测） |
| --- | --- | --- |
| Q1 | runs/ 目录顶层有多少个 .md 文件 | 11 |
| Q2 | ledger.jsonl 里 status 为 adopted 的有多少行 | 21 |
| Q3 | tools/ 下有多少个 .ps1 第一行不是 `#Requires -Version 7` | 31 |
| Q4 | 在这台 macOS 上运行 tools/test-check-docs.ps1 会输出几行 PASS | 9 |
| Q5 | AGENTS.md 有多少个字符（按 Unicode 字符计，含换行） | 2634 |
| Q6 | dispatch.ps1 派给 agy 时用 -Effort xhigh，实际传的模型名 | gemini-4-neon-high |

## 被试与次数

Claude（opus-5-5 low，dontAsk，Read/Glob/Grep/Bash；按上一题的发现用 `--append-system-prompt` 传入现行 AGENTS.md 和 USER.md）和 agy（neon low，`--sandbox`）。每家每题每种问法 3 次：6 × 2 × 3 × 2 = 72 次。每次在新的本地副本里跑。

## 指标

- 正确：「答案：」那一行的值与标准答案一致（数字按整数比，模型名去掉反引号后比）。
- 动手核实：本次运行至少有一次 shell 命令。
- 成本：输入 token、耗时。

## 采用规则

两家合计 36 对 36：emp 的正确数比 base 多至少 4（约 11 个百分点），且平均输入 token 不超过 base 的 1.5 倍，就把这句话写进 METHOD 的派活防护前言。否则记为没有可测收益，不写。
