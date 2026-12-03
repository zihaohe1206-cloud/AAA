# 三方架构讨论 · 第二轮（交叉批评与收敛）

三家（agy / Claude / Codex）的第一轮独立提案已经全部落盘：
- `experiments/open-discovery/proposal-agy.md`
- `experiments/open-discovery/proposal-claude.md`
- `experiments/open-discovery/proposal-codex.md`

请通读这三份文档，站在**工程落地、真实召回、防过拟合与额度成本**的立场，对**另外两家的提案**做锋利、具体的批评，并给出你支持的收敛方案。

把你的第二轮评审写入指定输出文件（控制在 1500 字以内，不要复述三份提案原文，只写分歧、漏洞和拍板建议；不要修改其他项目文件）。

必须正面回答以下 5 个收敛问题：
1. **互相挑刺**：指出另外两家方案里各 1–2 个「看起来很美、实际跑起来会踩大坑」的设计（例如风控/限流、额度开销、无人值守模式不可用、误杀或过度工程化）。
2. **原始池规模的甜点在哪？** Claude 主张日收 500–1500 条（含 Reddit 全量新帖 + V2EX 全站最新），agy/Codex 主张 250–400 条。考虑到 Arctic Shift 限流（1 秒/页）、无人值守超时和 LLM 粗分成本，v1 应该怎么定收集边界？
3. **「已知仓库的新事件被 `Known=true` 沉底」怎么修？** Codex 指出了 `gh:owner/repo` 会把 `claude-code`/`codex`/`antigravity-cli`/`pi-mono` 的新版本、新 issue 讨论全部判成 Known 沉底。你支持怎么改键或分层？
4. **LLM 粗分：单模型 low 档 vs 双模型交叉分歧？主动检索在无人值守模式下怎么做？** 给出明确取舍和理由。
5. **今天立刻动手做实验的最小 v1 清单**：按优先级列出今天要实测和对比的 4 组（例如 A 现行基线 / B1 同池+规则分轨 / B2 同池+LLM 语义粗分+分轨 / C 补宽采新源+LLM 粗分+分轨）以及具体要补哪几个新源（必须是在本机 Mac/Windows 免登录、免费、稳定可跑的）。
