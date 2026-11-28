# Read public Douyin posts (notes and videos) without logging in: title, author caption, image URLs.
#   pwsh tools/read-douyin.ps1 -Url https://www.douyin.com/note/7712688493389942035
#   pwsh tools/read-douyin.ps1 -Url https://v.douyin.com/xxxx/,https://www.douyin.com/video/123 -OutDir runs/2026-11-29/douyin
# How: a headless installed Chrome (or Edge) driven by agent-browser 0.45.0 (tools/douyin, pinned; restore with
# `npm ci --prefix tools/douyin`), a fresh temp profile per post, the browser's own User-Agent, no cookies imported.
# tools/douyin/extract.js picks the caption from the post's detail container. Video frames and audio are out of scope:
# a video's on-screen text needs a screenshot or the built-in browser; image URLs are signed and expire.
# Run from Claude's shell or a user terminal: in the Codex and agy sandboxes (2026-11-29) the MSIX pwsh does not start,
# Codex cannot start Chrome and agy's shell cannot see files outside its folder. Windows PowerShell 5.1 and 7. Keep ASCII.
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string[]] $Url,
    [string] $OutDir,
    [string] $Browser,
    [int] $Tries = 8
)
$ErrorActionPreference = 'Stop'
$pkg = Join-Path $PSScriptRoot 'douyin'
$cli = Join-Path $pkg 'node_modules/agent-browser/bin/agent-browser.js'
# 5.1 turns a native command's stderr into a terminating error under Stop; npm and agent-browser warn on stderr.
function Invoke-Quiet { $ErrorActionPreference = 'Continue'; $exe, $rest = $args; (& $exe @rest 2>&1 | ForEach-Object { "$_" }) -join "`n" }
function Invoke-AB { Invoke-Quiet node @args }
if (!(Test-Path $cli)) {
    Invoke-Quiet npm ci --prefix $pkg --no-audit --no-fund | Write-Verbose
    if (!(Test-Path $cli)) { throw "agent-browser missing; run: npm ci --prefix tools/douyin" }
}
if (!$Browser) {
    $Browser = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (!$Browser) { throw 'No Chrome or Edge found; pass -Browser <path>' }
}
$js = [IO.File]::ReadAllText((Join-Path $pkg 'extract.js'))
$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($js))
$sockets = Join-Path ([IO.Path]::GetTempPath()) 'aaa-read-douyin-sockets'
New-Item -ItemType Directory -Force $sockets | Out-Null
$env:AGENT_BROWSER_SOCKET_DIR = $sockets
$cfg = Join-Path $sockets 'config.json'
if (!(Test-Path $cfg)) { Set-Content $cfg '{}' -Encoding ascii }
$env:AGENT_BROWSER_CONFIG = $cfg
if ($OutDir) { New-Item -ItemType Directory -Force $OutDir | Out-Null }

foreach ($u in $Url) {
    # A malformed link (e.g. a truncated share text) is skipped with a warning instead of ending the batch (2026-11-29, pstack tdd).
    $uri = $null
    if (![Uri]::TryCreate($u, [UriKind]::Absolute, [ref] $uri) -or $uri.Scheme -ne 'https' -or $uri.Host -notmatch '(^|\.)douyin\.com$') { Write-Warning "skip non-douyin url: $u"; continue }
    # A direct link names its post; accept only a page that shows that post (a bounce may land on another one).
    $wantId = if ($uri.AbsolutePath -match '^/(note|video)/(\d+)') { $Matches[2] } else { '' }
    $session = 'dy' + [guid]::NewGuid().ToString('N').Substring(0, 12)
    $prof = Join-Path ([IO.Path]::GetTempPath()) "aaa-read-douyin-$session"
    $common = @($cli, '--session', $session, '--no-auto-connect', '--no-webmcp', '--profile', $prof, '--executable-path', $Browser)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $post = $null; $err = ''
    try {
        # Douyin keeps loading in the background, so 'open' often reports a load timeout while the post is ready.
        # Douyin sometimes bounces a direct /video/ link to its feed (/jingxuan); one fresh open usually lands.
        # The second open of a /video/<id> link goes through the feed modal, which carries the same post.
        for ($open = 1; $open -le 2 -and !$post; $open++) {
            $target = $uri.AbsoluteUri
            if ($open -eq 2 -and $uri.AbsolutePath -match '^/video/(\d+)') { $target = "https://www.douyin.com/jingxuan?modal_id=$($Matches[1])" }
            $openOut = (Invoke-AB @common open $target)
            for ($i = 0; $i -lt $Tries -and !$post; $i++) {
                $raw = (Invoke-AB @common --json eval -b $b64)
                try { $r = $raw | ConvertFrom-Json } catch { $r = $null }
                $res = if ($r -and $r.success) { $r.data.result } else { $null }
                $onPost = $res -and $res.url -match '/(note|video)/\d+|modal_id=\d+' -and (!$wantId -or $res.url -match "(/|modal_id=)$wantId(\D|$)")
                if ($onPost -and $res.caption) { $post = $res; break }
                if ($r -and $r.data.result.url -and $r.data.result.url -notmatch '/(note|video)/|modal_id=') { break }   # bounced
                Start-Sleep -Seconds 2
            }
            if (!$post) { $err = "open $open`: " + ((($openOut + $raw) -split "`n" | Where-Object { $_ -match '\S' } | Select-Object -Last 2) -join ' | ') }
        }
        if ($post) { $err = '' }
    } finally {
        Invoke-AB @common close | Out-Null
        Remove-Item -LiteralPath $prof -Recurse -Force -ErrorAction SilentlyContinue
    }
    $out = [pscustomobject]@{
        Url = $u; FinalUrl = $post.url; Kind = $post.kind; Title = $post.title; Author = $post.author
        Caption = $post.caption; Images = @(if ($post) { $post.images }); Seconds = [math]::Round($sw.Elapsed.TotalSeconds, 1)
        Ok = [bool]$post; Error = $err
    }
    if ($OutDir) {
        $id = if ($post.url -match '/(note|video)/(\d+)') { $Matches[2] } elseif ($post.url -match 'modal_id=(\d+)') { $Matches[1] } elseif ($wantId) { $wantId } else { $session }
        $out | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $OutDir "$id.json") -Encoding utf8
    }
    $out
}
