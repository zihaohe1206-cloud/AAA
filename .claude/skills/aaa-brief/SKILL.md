---
name: aaa-brief
description: Claude 专属开工状态简报：预执行 git status、最近提交、账本简报和额度检查，一轮完成上下文收集
---
以下是已预执行注入的当前 AAA 仓库实时状态（无需重复运行这四条命令），请据此直接用简洁中文汇报当前工作区状态、待办线索、可用额度，并结合 `NEXT.md` 建议下一步动作：

## Git 状态
!`git status -sb`

## 最近提交
!`git log -n 5 --oneline`

## 账本简报
!`pwsh -NoProfile -File tools/knowledge.ps1`

## 各家额度
!`pwsh -NoProfile -File tools/quota.ps1 -NoAgyTier`
