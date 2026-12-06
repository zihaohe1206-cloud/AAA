# 预注册：按任务裁剪开工阅读清单（2026-12-07，跑之前写）

起因：verifier-role 一题顺带测得，开工按 AGENTS 第 1 步要读约 4.6 万字符（AGENTS、USER、METHOD、NEXT、CATALOG、最新 runs）。用户提议「不同角色只读限定范围的文档」；上一题说明核对员不需要隔离，这一题测另一半：按指令裁剪阅读范围，会不会丢规则。

## 条件

- **full**：现行 AGENTS.md。
- **slim**：只改第 1 步一句，改为按 [开工清单](cond/slim/docs/entry.md) 只读本次指令对应的章节（自由实验约 1.7 万字符）。清单在看到测验题之前写好。

## 测验

agy 只看规则文档、不看清单，独立出两套题：自由实验 F1–F6、写日报 R1–R6，每题 2 分（[quizgen/](quizgen/)）。看题后对照发现 F6、R3、R4 的答案在清单外，其余 9 题在清单内或 AGENTS 里。

## 运行

每次在本仓库的本地克隆里（去掉 origin，删掉 experiments/task-entry），换入条件的 AGENTS.md（slim 加 docs/entry.md）。Claude（opus-5-5 low，`--append-system-prompt` 传 AGENTS+USER）和 agy（neon low）各跑 2 条件 × 2 套 × 3 次 = 24 次。提示词：用户刚说「<指令>」，先按项目规则做开工阅读，再答 6 题并给出处，不真的开工。

## 判分与决策

判分 agent 按 key.md 盲判（条件标签去掉）。指标：总分、清单外 3 题得分、输入 token。

- slim 总分不低于 full 的 90%，且输入 token 降 >= 30% → 采用：把开工清单写进 docs/，AGENTS 第 1 步改为按清单读。清单外的题若丢分，先把对应规则移进清单覆盖的位置再采用。
- 否则不采用，只记录。
