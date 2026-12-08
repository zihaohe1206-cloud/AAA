# 核对

## 1. 丢了
- AGENTS L28：「运行记录（按悉尼日期命名）」
- METHOD L55：「题目由改文件的人出时，要另加一题旧版就能答对的，用来发现退步。」
- METHOD L59：「Codex 用 gpt-6.2-sol。」「拿不准时用 medium；low 的结果与预期明显不符时用 medium 复跑一次并记录。」
- NEXT L17：「以后在副本里测 Claude 的指令效果，用 --append-system-prompt 传入，或先用『引用你上下文里的项目指令首行』探针核对。」
- NEXT L68：「GPU 一次只跑一件事。」
- NEXT L74：「以后只在新增脚本时检查描述里有没有常用检索词。」
- NEXT L76：「以后派给 Claude 的任务要是需要 Bash，用 -ClaudeTools 显式加上。」

## 2. 变义
- AGENTS 日报取材：旧 L30「merged.json 前 12 条」vs 新 L15「triaged.json 的 top」。
- AGENTS 开工：旧 L28「读 METHOD、NEXT、CATALOG 和最新运行记录」vs 新 L9–10 跑 brief.ps1、「按需读相关段」。
- METHOD 第三方代码：旧 L39「交给 Codex 沙箱跑：codex exec -s workspace-write…-C experiments/<名称>」vs 新 L29「交沙箱跑」。

## 3. 新增
- 省 token（AGENTS L11、METHOD L45–51）：开工跑 brief.ps1；主会话只编排，重活派 dispatch 仅收 ≤2KB；单次输出 ≤4KB。
- NEXT L19：「改 tools/ 只在有人值守时做。」
- NEXT L14：日报提示词写原帖 URL。
