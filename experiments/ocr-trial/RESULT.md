# alibaba/open-code-review 委托模式试跑（2026-11-29）：CLI 未跑通，不采用

来源：首次 `-GitHubTrending` 采样冒出的 [alibaba/open-code-review](https://github.com/alibaba/open-code-review/tree/d4f568f71d3a9d5c5ec972791b1509e40cd31ad1)（Apache-2.0，57k 星，阿里巴巴组织），[核实记录](../github-trending/leads/leads.md)。它的卖点是 `ocr` CLI 先列出纳入/排除的文件、按文件选规则，再分组隔离审查并复核定位。

## 做法

同一份已知答案的补丁（[review.patch](review.patch)：3 个埋点 + 上午已核清的 7 个真实问题，[对照记录](../code-review-2axis/RESULT.md)）。Codex（low，`-Web`，172 秒）按 [TASK](TASK.md) 读委托技能，从官方发行版下载 v1.14.4 Windows 二进制并核对官方 SHA-256，建本地 git 仓库重现两个提交，走 preview → rule → 审查。原生模式要模型 endpoint 和密钥，按本项目边界没用。

## 结果

- `ocr delegate preview` 和 `ocr delegate rule` 在 Codex 沙箱里都退出 1：`load rules: resolve repo dir ...: Access is denied.` 没拿到文件清单和规则。
- Claude 想在普通 shell 只跑这两个本地命令（不调模型），被权限分类器拒绝。按 METHOD 不换别家 agent 重试。所以 OCR 自己的「选文件 + 选规则」**未实测**；想看效果需要用户自己运行（命令见 [REPORT](REPORT.md)）。
- Codex 只能按技能的报告格式自己审：埋点 3/3；真实问题 4/7（弹窗回退随机命名、围栏可提前闭合、弹窗页作者、分词漏检），另把「空正文的帖子判失败」作为新角度提出。与上午 Codex 单次通审（5/7）相当，低于两家单审并集（10/10）。

## 结论

不采用。能测到的部分（宿主按它的格式审）没有超过现有做法；它独有的部分在本机两条路都没跑起来。保持 METHOD 里「关键工具改动交两家各单审取并集」。重开条件：用户愿意在自己的终端跑一次 `ocr delegate preview`，或 OCR 发布不依赖目录权限的版本。
