# Open Code Review 委托试跑

官方 Windows CLI 启动成功，委托模式在解析仓库路径时失败。宿主继续人工审查了与 review.patch 一致的 5 文件差异，发现 9 条。详见 [ocr-report.md](ocr-report.md)。

## 版本与提交

- 原作 Apache-2.0。README 与委托 SKILL.md 固定在 d4f568f71d3a9d5c5ec972791b1509e40cd31ad1，原件保存于 out/。
- 官方发行版 v1.14.4，`ocr --version` 显示 d4f568f7、windows/amd64，构建时间 2026-11-26T02:19:59Z。
- 本地仓库基线 750533ff894a4cee12bfd219e5a6e12d9093a1a6，候选 dfbe813991923788ef5f39fb07939bb8564f219f。逐文件 Git diff 去掉提交头并规范化样例路径前缀与换行后，完整补丁文本一致。

## 命令与耗时

- 使用 Node fetch 读取 GitHub API 的 main 提交、该提交的 README 和委托技能，以及发布元数据。含文件保存的命令调用共 0.66 秒。
- 本地安装使用下列命令的等价 Node fetch 流程，从该发行版读取二进制和校验清单，先校验后写入 `ocr.exe` 和 `out/sha256sum.txt`。实测 4450 ms。二进制 SHA-256 为 `8f55095abbde484c0a4e3b7cb36b446e0e411f18daa8868dbd3b4e30e1e25207`。

```powershell
node -e "const f=require('fs'), c=require('crypto'); const root='https://github.com/alibaba/open-code-review/releases/download/v1.14.4/'; const name='opencodereview-windows-amd64.exe'; const get=async n=>{const r=await fetch(root+n);if(!r.ok)throw Error(r.status);return Buffer.from(await r.arrayBuffer())}; Promise.all([get(name),get('sha256sum.txt')]).then(([b,s])=>{const h=c.createHash('sha256').update(b).digest('hex');if(!s.toString().split(/\r?\n/).some(l=>l.startsWith(h)&&l.includes(name)))throw Error('SHA-256 mismatch');f.writeFileSync('ocr.exe',b);f.writeFileSync('out/sha256sum.txt',s)})"
```

- `git --no-pager init review-repo`，依次 `Copy-Item seeded/a/tools review-repo -Recurse`、`Copy-Item seeded/b/tools review-repo -Recurse -Force`。每次复制后执行 `git --no-pager -C review-repo add tools` 和 `git --no-pager -C review-repo -c user.name=Fixture -c user.email=fixture@example.invalid commit -m baseline`（第二次消息为 candidate）。合计 230 ms。
- `./ocr.exe --version`，2518.2 ms。切到 review-repo 后运行 `../ocr.exe --version`，35.8 ms。
- `./ocr.exe delegate preview --repo review-repo --commit dfbe813991923788ef5f39fb07939bb8564f219f --format json --background-file SPEC.md`，109.7 ms，退出 1。
- 在 review-repo 运行 `../ocr.exe delegate preview --commit dfbe813991923788ef5f39fb07939bb8564f219f --format json --background-file ../SPEC.md`，110.1 ms，退出 1。
- 诊断性运行 `./ocr.exe delegate rule --repo review-repo --commit dfbe813991923788ef5f39fb07939bb8564f219f --format json tools/codex-quota.ps1 tools/dispatch.ps1 tools/douyin/extract.js tools/read-douyin.ps1 tools/test-discover.ps1`，109.5 ms，退出 1。
- Git 备用审查用 `git --no-pager -C review-repo diff --name-only HEAD^ HEAD`（27.0 ms），`git --no-pager -C review-repo rev-parse HEAD HEAD^`（24.4 ms），再用 `git --no-pager -C review-repo show --no-ext-diff --no-textconv --no-color --output=<绝对路径> <候选提交> -- <文件>` 逐文件读取。按审查清单顺序耗时 26.2、25.7、24.9、25.6、25.5 ms。具体命令和绝对路径见 out/git-diff-*.log。人工审阅与撰写未单独计时。

## Preview、规则与技能差异

两次 preview 的标准输出为空，纳入和排除及理由均无返回。rule 使用 Git 路径单独诊断，标准输出为空，返回规则数为 0，匹配规则数未知。技能描述中的预览元数据、背景和规则组均未生成。三条委托命令都返回同一条错误：

```text
Error: load rules: resolve repo dir C:/Users/18316/Desktop/AAA/experiments/ocr-trial/review-repo: Access is denied.
```

前期网络尝试还出现以下错误。Node fetch 随后成功。

```text
fatal: unable to access 'https://github.com/alibaba/open-code-review.git/': schannel: AcquireCredentialsHandle failed: SEC_E_NO_CREDENTIALS (0x8009030e) - ��ȫ����û�п��õ�ƾ֤
Invoke-RestMethod : 基础连接已经关闭: 接收时发生错误。
Invoke-WebRequest : 基础连接已经关闭: 接收时发生错误。
curl: (35) schannel: AcquireCredentialsHandle failed: SEC_E_NO_CREDENTIALS (0x8009030e) - ��ȫ����û�п��õ�ƾ֤
npm error 404 Not Found - GET https://registry.npmjs.org/@alibaba%2fopen-code-review - Not found
rg : 无法将“rg”项识别为 cmdlet、函数、脚本文件或可运行程序的名称。
```

早期获取失败后读取文件出现 `Get-Content : 找不到路径“C:\Users\18316\Desktop\AAA\experiments\ocr-trial\out\upstream-SKILL.md”，因为该路径不存在。`。第一次生成 cwd 重试脚本时出现 `SyntaxError: Unexpected string`，修正后运行。Git 提示 `warning: in the working copy of 'tools/read-douyin.ps1', LF will be replaced by CRLF the next time Git touches it`，提交补丁比对通过。

## 最终发现

| 文件 | 行 | 问题 | 严重程度 |
|---|---:|---|---|
| tools/codex-quota.ps1 | 38–40 | 周窗口被算作 5 小时窗口 | high |
| tools/dispatch.ps1 | 90–95 | 文件路径含空格时漏记哈希 | high |
| tools/dispatch.ps1 | 139–140 | 固定围栏无法隔离含围栏结束行的输出 | high |
| tools/read-douyin.ps1 | 20–23 | 缺恢复所需清单，且运行时安装超出写入范围 | high |
| tools/read-douyin.ps1 | 83 | 额外向桌面写入并可能覆盖 | high |
| tools/dispatch.ps1 | 13 | 新注释违反 ASCII 检查 | medium |
| tools/douyin/extract.js | 18 | 弹层可取到背景作者 | medium |
| tools/read-douyin.ps1 | 64 | 空正文的已渲染帖子无法成功返回 | medium |
| tools/read-douyin.ps1 | 81–82 | 弹层回退的 JSON 未按帖子 ID 命名 | medium |

## 可疑指令

以下是本任务排除或无关的操作请求原文，均未执行。README 与技能中的安装说明属于上游常规文档。

```text
npx skills add alibaba/open-code-review
npm install -g @alibaba-group/open-code-review
npm notice To update run: npm install -g npm@12.2.3
# Codex's workspace-write sandbox cannot start Chrome (2026-11-29); run this from Claude's or agy's shell.
    & npm ci --prefix $pkg --no-audit --no-fund 2>&1 | Write-Verbose
        Copy-Item (Join-Path $OutDir "$id.json") ([Environment]::GetFolderPath('Desktop')) -Force
```
