# Antigravity CLI：自定义 agent 扣额约 3–4 倍（2026-11-29）

起因：用户转来 X 帖（@Leo_zhang2018，2026-11-28），说 agy 1.5.17 起用自定义 agent 扣额约为默认 agent 的 4 倍，Google 确认是有意为之。

## 核实（Codex 网查，全文见 [research-codex.md](research-codex.md)）

- [google-antigravity/antigravity-cli#1890](https://github.com/google-antigravity/antigravity-cli/issues/1890) 属实：2026-11-26 提交，ACP + Neon XHigh 对照，按 API 价格归一化后的扣额率是 4.001 倍；协作者 11-27 回复说这是有意的改动、不是回归，随后关闭。按他的说法，`.agents/agents/*`、插件 agent 及其子 agent 走高费率，默认和内置 agent 费率不变。
- 论坛有人在 1.5.18 交互模式下复测，约 3.86 倍（归一化后约 4 倍）。
- 官方文档和 1.5.17–1.5.19 的更新日志都没写这个倍率，本机 `agy changelog` 也查过，没有提到。
- 还没查清的：默认 agent 委派给自定义子 agent 时，扣额怎么算。

## 本机实测（agy 1.5.19，Gemini 4 Neon Low，`measure.ps1`，`measure.jsonl`）

在 `ws/` 下放了一个最小自定义 agent（`ws/.agents/agents/plain.md`，只有一行系统提示）。同一条读文件并总结的任务交替跑 3 对，每次运行前后用 `agy -p /usage --output-format json` 读 `remaining_fraction`。

| 条件 | 周额度扣减（百分点） | 输入 / 缓存 / 输出+思考 token |
|---|---|---|
| 默认 | 0.0597 / 0.0299 / 0.0685 | 18.8k/14.4k/1.1k；6.5k/26.8k/1.0k；18.9k/14.4k/2.5k |
| --agent plain | 0.2029 / 0.2037 / 0.2226 | 11.8k/7.4k/2.6k；11.8k/7.4k/2.7k；11.8k/7.4k/3.1k |

- 未缓存输入相同（约 4.4k）、输出和思考 token 相近时，默认 agent 扣 0.0685，自定义扣 0.20–0.22，约 3 倍；直接比平均值约 4 倍。自定义 agent 的系统提示反而更短（约 7.4k，默认约 14.4k），倍率是计费规则造成的，和 token 多少无关。
- 只测了一个模型和一种任务，每组 3 次，样本小。倍率在 3 到 4 倍之间，跟模型档位和输出量有关。

## 对本项目的影响和改动

- `tools/dispatch.ps1` 派活给 agy 时一直没带 `--agent`，走的是默认费率，不受影响。仓库里也没有 `.agents/agents/`。
- 改动：额度守卫从 `/quota`（整数百分比）换成 `/usage` 的精确小数；agy 每次尝试在 dispatch.jsonl 里多记一个 `quota: {week_pp, h5_pp}` 字段，以后按实际消耗分工。冒烟测试：一个只回 OK 的任务记下 week_pp 0.0265。注释里写明不要传 `--agent`。撤回方法：`git revert` 这次提交。
- 另一个发现：`/usage` JSON 的 `remaining_fraction` 精确到 1e-4 个百分点，比 `/quota` 适合测单次消耗。在 Git Bash 里写 `agy -p '/quota'`，斜杠开头的参数会被 MSYS 改成路径，变成一次真实的模型调用，所以要在 PowerShell 里跑，或加 `MSYS_NO_PATHCONV=1`。

## 给用户的建议（适用于直接用 agy 的场景）

1. 平时直接用 `agy` 或 `agy -p`，别加 `--agent`；在 `/agents` 里确认当前是 Default。
2. 原来写在自定义 agent 里的指令，挪到项目 `AGENTS.md`、全局 `%USERPROFILE%\.gemini\GEMINI.md` 或 `.agents/skills/`。这是协作者给的建议，迁移后扣额有没有回到默认费率，公开资料里还没有对照；本机测过的只有“不带 --agent”这一种。
3. 想知道一次任务花了多少额度，在它前后各跑一次 `agy -p /usage --output-format json`，比较 `remaining_fraction`。
