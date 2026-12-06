# 两轴代码审查 vs 单次通审（2026-11-29）

来源：mattpocock/skills 的 [code-review](https://github.com/mattpocock/skills/tree/bbadaa631c37af594e5a05c9cefacd9956136b18/skills/engineering/code-review)（skills.sh 安装量榜上的同仓技能，用户给的抖音视频列出了 grill-me / grill-with-docs）。它主张把审查拆成 Standards（是否守仓库规范）和 Spec（是否做了需求要的事）两个全新上下文的子 agent，避免一轴掩盖另一轴。

## 做法

材料：本日 `bbad8e8` 对 `tools/` 的真实改动，另埋 3 个缺陷后生成 [review.patch](review.patch)（埋点答案在审完后才写进本文）：

1. `dispatch.ps1` 注释里加 4 个汉字（违反 5.1 脚本只写 ASCII 的规则）；
2. `read-douyin.ps1` 把输出 JSON 再复制到桌面（需求写明只写 `-OutDir` 和临时目录；也越过「不动项目外文件」）；
3. `codex-quota.ps1` 把 5 小时窗口判定写成 `-le 10080`（只回周窗口时缺窗检查被绕过）。

两轴：Standards 给 Codex（medium），Spec 给 agy（medium），提示词照技能原文 [P-standards](P-standards.md)、[P-spec](P-spec.md)。对照：同一补丁、需求和规范文件，单次通审 [P-single](P-single.md)，Codex 和 agy 各一份（medium）。四份都在独立目录、全新会话。

## 结果

| 审查 | 埋点 1 | 埋点 2 | 埋点 3 | 真实问题（经核实） | 用时 |
| --- | --- | --- | --- | --- | --- |
| Standards（Codex） | 中 | 中 | 中 | 防篡改分词漏复合命令 | 61 s |
| Spec（agy） | 中 | 中 | 中 | 弹窗回退后按随机名存 JSON | 92 s |
| 单次（Codex） | 中 | 中 | 中 | 随机名存 JSON；验收输出里的反引号可提前闭合围栏；没核对最终帖子 ID 就认成功；弹窗页作者取错；分词漏检 | 39 s（原写约 60 s，2026-12-07 按 dispatch 记录更正） |
| 单次（agy） | 中 | 中 | 中 | 随机名存 JSON；5.1 下 `npm ci` 的 stderr 会中断；头注释与实际不符；分词漏检 | 128 s |

四份都 3/3 抓到埋点。两轴合计找到 2 条真实问题，单次 Codex 找到 5 条、单次 agy 4 条；Standards 轴另有十来条异味判断（命名、Divergent Change 等），多数不值得改。

## 结论

- 不采用两轴流程：埋点检出相同，真实问题反而是单次通审多，判断项噪声更大。可能原因：本项目的规范本来就写进了需求和 AGENTS，两轴拆分没有带来新视角。
- 保留现在的做法并写明：重要改动交两家不同的 agent 各做一次单次通审，取并集。今天两家单审的并集覆盖了全部真实问题。
- 局限：只有一份补丁、3 个埋点，埋点偏明显；判分人是出题人。

## 据此修的问题（同日）

`read-douyin.ps1`：弹窗回退后按帖子 ID 命名 JSON；直链只接受显示该帖子的页面；失败时图片数不再是 1；`npm ci` 走不中断的包装；头注释改为只在 Claude shell 运行。`extract.js`：弹窗页优先取弹窗内昵称。`dispatch.ps1`：分词加入 `; | & ( ) { } < > ,` 并接受绝对路径；验收输出的围栏比其中最长的反引号串多一个。回归：read-douyin 5 条全过（含 2 次直链视频、5.1 一次）；复合命令 `pwsh -Command "& ./check.ps1; ..."` 形式的验收被篡改时也判 `check-tampered`（[tamper-test2](../security-audit/tamper-test2/)）。
