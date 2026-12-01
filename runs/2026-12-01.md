# 2026-12-01（悉尼）

## 无人值守日报

- **窗口**：UTC 2026-11-30 03:46:00 至 2026-12-01 03:28:57。`merged.json` 9 个分片，合并 104 项。
- **核实来源**（通过联网检索核对原文）：OpenAI 官方 API 弃用文档（`platform.openai.com/docs/deprecations`）、Google 官方博客（`blog.google`）、GitHub（`Dpro-at/Girru`、`bex-co/bex`、`francozanardi/tscaps`、`vicotrbb/cubebot`、`inclusionAI/Skill-Venus`、`skorokithakis/symphony`、`google-antigravity/antigravity-cli` issue #1890 相关讨论）、Hacker News（50706920 等）、Hugging Face（`inclusionAI/Skill-Venus-Embedding-0.6B` / `Skill-Venus-Data`）、产品官网（`akinly.ai/builders`、`darkvectorcognition.ai/mergelock/`、`symphony.stavros.io`）及媒体对 Dario Amodei 11 月 30 日文章的报道。14 条线索已写进 `runs/2026-12-01/ledger-add.jsonl`（5 条 `parked` 均带 `reopen` 条件）。
- **入选**：
  1. **OpenAI API 12 月 11 日停用 `gpt-5`、`gpt-5-mini`、`o3` 等快照**（源于前 12 第 5 条 `TalMatalon/apifix`）：核实 OpenAI 官方弃用文档确有其事，距今仅剩 10 天，直接提醒排查硬编码模型 ID；未推荐未经核实的第三方 GitHub Action。
  2. **Google 搜索服务历史记录新增独立 AI 训练退出开关**（`merged.json` 第 26 条，HN）：核实 Google 11 月 30 日官方博客，将历史记录与模型训练解耦，用户可保留历史同时拒绝未来数据用于 AI 训练，直接可操作。
  3. **Google Antigravity CLI 撤回自定义 Agent 的 4 倍额度消耗**（`merged.json` 第 34 条，HN）：本机主力之一是 `agy`，官方在 issue #1890 撤回 4 倍扣费且无需升级客户端，直接影响本机日常用法。
- **页脚补充**：Anthropic CEO Dario Amodei 宣布下一代前沿模型预训练推迟至少 6 周并试行 14 天递归自改进冷静期（行业节奏，不改变当下用法）；inclusionAI 开源 `Skill-Venus` 技能检索模型与语料（先 `parked`，等本地技能数量增长或 `inventory.ps1` 漏检时再看）。
- **落选**：
  - `dsh-our-free-model`（前 12 第 1 条）：上期 `2026-11-30.html` 已完整报道「先别装」，无新证据，不重复。
  - `Dpro-at/Girru`（第 2 条）、`vicotrbb/cubebot`（第 7 条）、`akinly.ai/builders`（第 12 条）、`symphony.stavros.io`（第 23 条）：或仅作者自述缺对照、或重度依赖 Kubernetes / Linux Bubblewrap 不适合本机 Windows 桌面、或尚未有独立安全/提示注入评估，均记 `parked` 并附重看条件。
  - `bex-co/bex`（第 3 条）、`francozanardi/tscaps`（第 6 条）、`nemor1-bit/agentguard`（第 10 条）、`MergeLock`（第 22 条）：与个人 AI 工作流无关、未核实到仓库正文，或是商业付费 GitHub App（本项目本地 Git 且不付费），记 `rejected`。
  - 前 12 里其余 `agentlayover.io`（第 4 条）、`path-of-exile-build-planner`（第 8 条）、`voyager-so/vork`（第 9 条）、`derrickcpp.com`（第 11 条）仅看标题与当前方向无关，未展开、未记账。
- **未能核实**：`TalMatalon/apifix` 与 `nemor1-bit/agentguard` 仓库原文未能检索到，已按未核实处理；Antigravity 自定义 agent 恢复标准扣费为官方回复转述，本机未做前后对照实测。
