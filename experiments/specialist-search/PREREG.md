# 预注册：专职检索子 agent 对照（2026-12-06，跑之前写）

原作：Peregrine 博客 [Specialist subagents for faster agentic search](https://peregrine.io/resources/specialist-subagents-for-faster-agentic-search)（2026-12-03）。主 agent 用前沿模型，检索交给"高吞吐、少推理"的快模型子 agent；三条设计要点：主 agent 先给出明确的检索范围、子 agent 找到第一条有据结果就上报、主 agent 可追问。作者自报中位耗时 -17%、主 agent 上下文增长 -41%，未给样本量、质量指标和代码。

## 条件

- **direct**：`claude-opus-5-5 --effort low`，工具 Read/Glob/Grep/Bash，自己检索。
- **spec**：同一主 agent，多给 Agent 工具和一个 `searcher` 子 agent（`--agents` 定义，model haiku，工具 Read/Glob/Grep/Bash）；系统提示要求主 agent 把检索交给 searcher、给出明确范围，拿到结果后可用一次 Read 核对。searcher 的提示词按原作三条要点写（见 run.py）。

## 题目

6 道仓库检索题，题面只描述实验内容、不给目录名，答案在仓库里唯一（跑前已 grep 核对）。每题每条件 3 次，共 36 次。在本仓库的本地克隆（去掉 origin）里只读运行。

## 指标

正确率（最后一行"答案："按正则判分）、墙钟耗时、总费用（`total_cost_usd`）、主 agent 上下文增长（主线程最后一次与第一次调用的输入 token 之差，原作的定义）。

## 决策规则

spec 正确数不低于 direct，且（中位耗时降 >= 15% 或中位费用降 >= 20%）→ 采用：把 searcher 写进项目的子 agent 定义并在 METHOD 里写用法。否则不采用，只记账。
