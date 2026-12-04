# claude -p：dispatch 是否平时也传 `--tools`（2026-12-04）

交接队列第 13 项。环境：Mac，Claude Code 2.1.333，`claude-opus-5-5 --effort low`，在只有三个数字文件的空目录里跑（不加载项目 CLAUDE.md）。脚本见 [run.sh](run.sh)，每种配置各跑 1 次。

## 先查已有做法

- 官方 CLI 文档：`--allowedTools` 只是预先批准，要真正限定工具集得用 `--tools`。
- 第三方文章（startdebugging.net，2026-11）提醒：`--tools` 列表不含 `ToolSearch` 时，MCP 工具定义会一次全部加载。文中有一次健康检查从 2.8K 涨到 43 万 token，建议加上 `ToolSearch` 或 `--strict-mcp-config`。
- 本项目账本：12 月 2 日本机测过，默认约 34–36K token，用 `--tools` 后约 8–11K，但只在 `-Unattended` 时启用。

## 实测

四种配置：

- A = 现状（`acceptEdits` + `--allowedTools`）
- B = `--tools Read,Write,Edit,Glob,Grep`
- C = B 加 `ToolSearch`
- D = B 加 `--strict-mcp-config`

表中的输入合计是 input、cache_creation、cache_read 三项之和。

| 任务 | 配置 | 通过 | 轮数 | 输入合计 | 费用 USD |
|---|---|---|---|---|---|
| 只回 OK | A | 是 | 1 | 35,283 | 0.0958 |
| 只回 OK | B | 是 | 1 | 6,588 | 0.0231 |
| 只回 OK | C | 是 | 1 | 6,588 | 0.0061 |
| 只回 OK | D | 是 | 1 | 6,588 | 0.0061 |
| 读 3 个文件求和写文件 | A | 是（100） | 5 | 110,511 | 0.1202 |
| 读 3 个文件求和写文件 | B | 是（100） | 5 | 27,752 | 0.0511 |
| 读 3 个文件求和写文件 | C | 是（100） | 5 | 25,240 | 0.0501 |
| 读 3 个文件求和写文件 | D | 是（100） | 5 | 20,730 | 0.0200 |

- 每轮输入从约 35K 降到约 6.6K（少了 81%），单次费用降到 1/2.4 到 1/4，答案和轮数都没变。
- B、C、D 第一题的输入合计完全相同，说明本机的 `claude -p` 没有加载 MCP 定义，文章说的 ToolSearch 陷阱这里没出现。配置之间的费用差主要来自缓存命中，不代表哪种配置更好。
- 能力上，A 本来也拿不到 Bash：`-p` 下没预先批准的工具会被拒绝，只有只读命令可能放行。dispatch 的 `-Check` 由脚本自己跑，所以去掉 Bash 不影响验收。

## 改动

`tools/dispatch.ps1` 派活给 Claude 时始终传 `--tools $ClaudeTools --strict-mcp-config`，免得以后装了连接器、MCP 定义整批加载。

`-Web` 时追加 `WebFetch,WebSearch`。原先 `-Web` 对 Claude 不起作用，Claude 靠默认工具集联网；加了白名单后必须显式补上这两个。

`-Unattended` 只额外切换到 `dontAsk`。

验证：

- `test-dispatch` 23/23 通过。
- 真实 dispatch 两次：求和任务 `-Check` 通过（9 秒）；`-Web` 读 example.com，回答 "Example Domain"，没有权限被拒，输入合计 15,311（10 秒）。

撤回：`git revert` 本次提交，或把 `$extra` 改回只在 `-Unattended` 时传 `--tools`。

## 未测

- Windows 上的 test-dispatch（已并入 NEXT 第 12 条的 Windows 复跑）。
- 要读很多文件的大任务：工具定义只占固定的一块，任务越长，相对节省越小；求和任务的费用降到 1/2.4 到 1/4。
