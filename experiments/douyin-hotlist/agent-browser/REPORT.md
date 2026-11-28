# 抖音免登录无头读取实测

2026-11-29（悉尼）。**PASS**。用 agent-browser 0.45.0 无头读取了三个原始抖音 URL，并在本地 PowerShell 7.7.0 中运行 `pwsh -NoProfile -File check.ps1`，输出 `PASS`。三条记录包含页面标题、meta description、作者全文和去重后的 `aweme-images` 图片地址。视频没有取得 9.8 秒画面。

## 安装与运行

读取了本地 npm 包的 README 和 CLI 帮助。实验目录已有 `npm init -y` 生成的项目及固定版本依赖，本轮用 `npm ls agent-browser` 和 `npx agent-browser --version` 确认为 0.45.0。全程使用本地 npm 包。

优先试了已安装的 Edge 158.0.4370.45 和 Chrome 158.0.8127.37。两者自动启动失败后，从 Google 的 Chrome for Testing 清单下载了 Chrome Headless Shell 158.0.8127.88。压缩包为当前目录的 `.chrome-headless-shell.zip`（127,879,225 字节），解压目录为 `chrome-headless-shell-win64/`（297,885,803 字节），入口为 `chrome-headless-shell-win64/chrome-headless-shell.exe`。每条 URL 用不同的新会话和新建配置目录，关闭自动连接与 WebMCP。

## 结果

| 帖子 | 导航／读取并写入 | 图片数 | 与内置浏览器记录的比较 |
| --- | ---: | ---: | --- |
| [note1](out/note1.txt) | 3.379 秒／3.854 秒 | 1 | 作者正文覆盖记录里的八个项目，包括 hallmark、security-audit-skill 和 plannotator。 |
| [video2](out/video2.txt) | 15.791 秒／16.243 秒 | 0 | 标题和说明与记录里的 GitHub 全球安装量 TOP10 对得上。内置浏览器从画面读出的十项顺序无法核对。 |
| [note3](out/note3.txt) | 4.372 秒／4.839 秒 | 13 | 作者正文里的五个项目和 13 张图与记录一致。 |

计时从对应帖子的首次 `npx` 调用开始，含启动浏览器。标题取自 `document.title`，正文取自 `h1` 并保留换行，图片取自服务器渲染 DOM 的 `img.src`，以完整 URL 去重。上一轮的对照记录见 [内置浏览器实测](../SOURCES.md)。

这三个 URL 在搜索索引版 HTML 中可免登录读取。用无状态的 HTTP 客户端发送相同 User-Agent，三次均返回 HTTP 200 和作者正文，首个请求未携带 Cookie。浏览器也未导入任何 cookie 或登录状态。标准 User-Agent 的无状态 HTTP 对照在三个 URL 上都返回了 72,914 字节的脚本页，页面脚本会尝试设置匿名 cookie 后重载。由此只能确认搜索索引版首个请求无需 cookie。视频页的 `<video>` 仅有封面，`currentSrc` 为空且 `readyState=0`；公开移动分享页也未找到对应的播放 URL，因此未生成 `out/video2.png`。

## 错误原文

本轮 Edge 自动启动耗时 7.011 秒，Chrome 自动启动耗时 1.140 秒。给已安装的 Chrome 换用成功方案的参数与 User-Agent，导航仍在 30.576 秒超时。下载的 Headless Shell 仅加 `--disable-gpu` 时，视频导航耗时 30.646 秒。换用单进程参数和常规 User-Agent 后，两个图文页分别在 28.789 秒和 28.229 秒超时，视频页在 27.781 秒超时。浏览器与本地验收入口的原始错误如下。

```text
✗ Auto-launch failed: CDP connection closed
✗ Auto-launch failed: CDP response channel closed
GPU process isn't usable. Goodbye.
Runtime.evaluate timeout
✗ Failed to read: 由于连接方在一段时间后没有正确答复或连接的主机没有反应，连接尝试失败。 (os error 10060) (the command reached the daemon but no response came back; it may or may not have run, so it was not retried)
✗ Timed out after 25000ms waiting for load state 'load'
⚠ page_wedged: the active tab (https://www.douyin.com/video/7711260144193278683) stopped responding; if it still does not respond, the next command that times out replaces it with a blank tab
程序“pwsh.exe”无法运行: 系统无法访问此文件。
```

系统 PATH 上的 PowerShell 应用别名启动失败。本轮从 PowerShell 官方发行版解压便携版本到 `.pwsh/`，临时把该目录加入当前进程的 PATH，随后用原命令完成验收。验收脚本保持原样。

## read-douyin 的最小命令

可以把这条路径做成公开帖子文字读取脚本。输入为抖音原帖 URL，输出为标题、meta description、作者正文及匹配的图片 URL。以下是本轮实测命令的最小形式。`.trial-config.json` 内容为 `{}`。

```powershell
# Empty directory setup
$env:npm_config_cache = Join-Path $PWD '.npm-cache'
npm.cmd init -y
npm.cmd i agent-browser@0.45.0 --save-exact
npx.cmd --no-install agent-browser --version
npx.cmd --no-install agent-browser --help

# Reuse the locally extracted Chrome Headless Shell
$env:AGENT_BROWSER_SOCKET_DIR = Join-Path $PWD '.sockets'
$env:AGENT_BROWSER_CONFIG = Join-Path $PWD '.trial-config.json'
$env:AGENT_BROWSER_ARGS = '--disable-gpu,--single-process,--in-process-gpu,--use-angle=swiftshader'
$session = [guid]::NewGuid().ToString('N')
$a = @('--no-install','agent-browser','--session',$session,
  '--no-auto-connect','--no-webmcp','--profile',"$PWD/.fix-$session",
  '--executable-path',"$PWD/chrome-headless-shell-win64/chrome-headless-shell.exe",
  '--user-agent','Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)')
$js = @"
(() => {
  const h = document.querySelector('h1');
  if (!h || !document.title) throw Error('Missing post');
  const caption = h.cloneNode(true);
  caption.querySelectorAll('br').forEach(br => br.replaceWith('\n'));
  const description = document.querySelector('meta[name=description]')?.content;
  if (!description) throw Error('Missing description');
  return {
    url: location.href,
    title: document.title,
    description,
    caption: caption.textContent.trim(),
    images: [...new Set([...document.images].map(i => i.src).filter(s => s.includes('aweme-images')))]
  };
})()
"@
$encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($js))
try {
  npx.cmd @a open $url
  if ($LASTEXITCODE) { throw 'Navigation failed' }
  npx.cmd @a --json eval -b $encoded
  if ($LASTEXITCODE) { throw 'Extraction failed' }
} finally {
  npx.cmd @a close
}
```

搜索索引版的 HTML 结构和可用性由站点决定，三条样本不能覆盖所有公开帖。脚本投入日常使用前应校对最终 URL 与帖子 ID，并在缺少正文时明确返回失败。推荐流也出现同类图片时，需要按主帖容器限定范围。图片链接含签名，有有效期。此次只测试了 Codex 的 Windows shell，Claude 和 agy 的运行环境尚未复测。

[agent-browser v0.45.0](https://github.com/vercel-labs/agent-browser/tree/v0.45.0) · [Chrome for Testing 下载清单](https://googlechromelabs.github.io/chrome-for-testing/last-known-good-versions-with-downloads.json) · [PowerShell 7.7.0](https://github.com/PowerShell/PowerShell/releases/tag/v7.7.0)

## 可疑指令

下列文字是原样引用的第三方数据。

来自本地 npm 包 README 和 CLI 帮助的操作指令：

```text
npm install -g agent-browser
agent-browser install           # download Chrome for Testing (first time only)
npx skills add vercel-labs/agent-browser
Use `agent-browser` for browser automation. Before the first use, run
`agent-browser skills get core` and follow it.
```

来自 note1 作者正文：

> - 接续项目：claude-mem 把相关上下文带回后续会话，安装前先核对你所用 Agent 支持记录还是仅检索。

来自 video2 作者正文：

> 直接发给你的ai就可以安装

来自 video2 评论：

> AI，智慧的化身，点亮未来之光，携手共创辉煌人生。兄弟，这个方向我研究很久，没有任何费用，主页交流中心欢迎交流。

来自 note3 作者正文：

> 东西再多，肯拆开讲清楚的才有人天天回来。你手上有没有一个软件，用了两年还不知道它是怎么做的？
