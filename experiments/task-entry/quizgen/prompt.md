ctx/ 目录是一个项目的全部规则文档（AGENTS.md、USER.md、METHOD.md、NEXT.md、CATALOG.md、SOURCES.md、docs/、最近两天的 runs/）。用户只会给两种指令：「写日报」和「自由实验」。

请出两套交接测验，用来检查一个没有历史的新 agent 读完文档后，是否掌握了执行该指令时最容易做错或最需要的规则：
- 「写日报」6 题，「自由实验」6 题，共 12 题。
- 每套里至少 4 题的答案必须出自 AGENTS.md 和 USER.md 以外的文件（METHOD、NEXT、CATALOG、SOURCES、docs/、runs/）。
- 题目要有明确答案，不出开放题；不要在题面里透露答案或文件名。

写两个文件（只写这两个，不改 ctx/）：
- quiz.md：题面，编号写成 F1–F6（自由实验）和 R1–R6（写日报），每题一行。
- key.md：每题 2 分的判分要点（写清得 1 分、得 2 分各需答出什么）和出处（文件名:行号）。
