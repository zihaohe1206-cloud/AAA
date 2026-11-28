# 三条抖音原文（2026-11-29 Claude 用应用内置浏览器读取，未登录，关掉登录弹窗即可）

方法：打开短链 → 关登录弹窗 → 用页面脚本取正文最短的含关键词元素；视频帖暂停后逐秒定位并截取画面放大读字。

## 1. AI测评官 图文「GitHub 11月热榜」 https://www.douyin.com/note/7712688493389942035 （2026-11-27 发布）

正文：8 个项目——hallmark（生成、重设计和检查页面，减少模板感）；Cloudflare security-audit-skill（组织多 Agent 审计，再独立验证发现）；OpenMausBot（聊天式入口）；t3code（管理已登录的编程 Agent）；plannotator（批注计划和代码）；claude-mem（把上下文带回后续会话）；anthropics/skills（技能示例）；instagram-agent-skill（脚本、文案和账号复盘）。

## 2. KK日记 视频「GitHub全球安装量TOP10 安装量最多的十个skill」 https://www.douyin.com/video/7711260144193278683 （2026-11-23 发布，10 秒，名单只在画面里）

01 find-skills 找到适合任务的技能；02 hyperframes-cli 命令行制作、预览和导出视频；03 agent-browser 自动浏览、填表和提取内容；04 hyperframes；05 grill-me；06 design-mobile-apps 按需求生成 App 界面设计稿；07 media-use 查找、生成和导入视频素材；08 reddit-automation 寻找讨论，起草待审回复；09 hyperframes-registry 搜索并接入动画组件和场景块；10 grill-with-docs 追问方案，记录术语。

## 3. 勒布朗小甜甜 图文「GitHub飙升榜｜新面孔是个渲染库」 https://www.douyin.com/note/7707836232268631330 （13 张图）

正文：ANR（三天 1,477 星，神经渲染 C++ 库）；openfilm（给编码智能体装视频能力，用真编辑器改）；VoiceStudio（本机配音和克隆）；nectarlink（手机电脑同步通知、剪贴板、文件，无账号无服务器）；rea（从界面追到二进制，45.7 万星）。

## 本地已有（2026-11-29 核对，不重下）

| 项目 | 本地位置 | 既有结论 |
| --- | --- | --- |
| rea | `~/Desktop/rea`（用户下载，非 git 克隆）、`~/.agents/skills/reverse-engineer-anything` | 用户已下，本项目外，不动 |
| find-skills | `~/.codex/skills/find-skills` | 11-24 核对与上游一致，保留 |
| hyperframes / -cli / -registry | `~/.codex/.tmp/plugins/plugins/hyperframes/skills` | 11-27 Codex 实测 0.9.96 通过，列为视频备选（[记录](../video-hyperframes/)） |
| claude-mem | 无 | 11-28 评估不采用（账本） |
