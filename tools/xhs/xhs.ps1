# Read-only Xiaohongshu access for every agent on this machine (keep ASCII).
# Talks to a local xiaohongshu-mcp server (github.com/xpzouying/xiaohongshu-mcp v2.8.0)
# and only exposes search / note detail / login check. Publish, comment, like are not wrapped.
#   (every query below starts the server on demand if it is not running)
#   pwsh tools/xhs/xhs.ps1 -Start              # start server (headless) ahead of time
#   pwsh tools/xhs/xhs.ps1 -Status             # check_login_status
#   pwsh tools/xhs/xhs.ps1 -Search 'keyword' [-Limit 10]
#   pwsh tools/xhs/xhs.ps1 -FeedId <id> -XsecToken <token>
#   pwsh tools/xhs/xhs.ps1 -Stop
#   pwsh tools/xhs/xhs.ps1 -Login               # USER runs this: opens a browser window with a QR code to scan
# Errors start with a code the agent can act on: UNSUPPORTED_PLATFORM, NOT_LOGGED_IN, NETWORK_DOWN, SERVER_FAILED.
# Binaries in bin/, browser cache in home/, login + token + logs in data/ (all git-ignored, never commit: public repo).
# Skill: .agents/skills/xhs-reader/SKILL.md
[CmdletBinding(DefaultParameterSetName = 'Status')]
param(
    [Parameter(ParameterSetName = 'Search', Mandatory)] [string]$Search,
    [Parameter(ParameterSetName = 'Search')] [int]$Limit = 10,
    [Parameter(ParameterSetName = 'Detail', Mandatory)] [string]$FeedId,
    [Parameter(ParameterSetName = 'Detail', Mandatory)] [string]$XsecToken,
    [Parameter(ParameterSetName = 'Status')] [switch]$Status,
    [Parameter(ParameterSetName = 'Start')] [switch]$Start,
    [Parameter(ParameterSetName = 'Stop')] [switch]$Stop,
    [Parameter(ParameterSetName = 'Login')] [switch]$Login,
    [string]$Endpoint = 'http://127.0.0.1:18060/mcp'
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$bin = Join-Path $root 'bin/xiaohongshu-mcp-darwin-arm64'
$data = Join-Path $root 'data'
$tokenFile = Join-Path $data 'auth-token.txt'
$loginBin = Join-Path $root 'bin/xiaohongshu-login-darwin-arm64'
if (-not $IsMacOS) { throw 'UNSUPPORTED_PLATFORM: only the macOS arm64 build is installed (tools/xhs/bin). On Windows download the windows-amd64 release of xpzouying/xiaohongshu-mcp v2.8.0 and add its path here.' }
if (-not (Test-Path $bin)) { throw "SERVER_FAILED: missing $bin. Re-download xiaohongshu-mcp v2.8.0 darwin-arm64 (see DEPENDENCIES.md) into tools/xhs/bin and check SHA-256." }
New-Item -ItemType Directory -Force -Path $data | Out-Null

function Test-Net {
    # Xiaohongshu answers 2xx/3xx when reachable; a TLS reset (seen 2026-12-03 when the user's proxy mode changed) throws.
    try { $null = Invoke-WebRequest -Uri 'https://www.xiaohongshu.com/' -Method Head -MaximumRedirection 0 -SkipHttpErrorCheck -TimeoutSec 8; return $true } catch { return $false }
}

function Get-Token {
    if ($env:XHS_MCP_TOKEN) { return $env:XHS_MCP_TOKEN }
    if (Test-Path $tokenFile) { return (Get-Content -Raw $tokenFile).Trim() }
    return ''
}

function Test-Up {
    try { $null = Invoke-WebRequest -NoProxy -Uri ($Endpoint -replace '/mcp$', '/health') -TimeoutSec 3; return $true } catch { return $false }
}

function Start-Server {
    if (Test-Up) { return 'already running' }
    if (-not (Test-Path (Join-Path $data 'cookies.json'))) { throw "NOT_LOGGED_IN: no cookies yet. Ask the user to scan the QR code: pwsh tools/xhs/xhs.ps1 -Login" }
    if (-not (Test-Path $tokenFile)) {
        $t = -join ((1..32) | ForEach-Object { '{0:x}' -f (Get-Random -Maximum 16) })
        Set-Content -Path $tokenFile -Value $t -NoNewline
    }
    # HOME points inside the project so the bundled browser cache stays here (Go UserCacheDir on darwin uses HOME).
    $env:HOME = Join-Path $root 'home'
    $env:COOKIES_PATH = Join-Path $data 'cookies.json'
    $env:AUTH_TOKEN = Get-Token
    $log = Join-Path $data 'server.log'
    # xhs-launch.sh redirects to files itself and setsid()s, so the server survives this pwsh exiting.
    $env:XHS_LOG = $log
    $env:XHS_ERR = Join-Path $data 'server.err'
    $p = Start-Process -FilePath '/bin/sh' -ArgumentList (Join-Path $PSScriptRoot 'xhs-launch.sh'), $bin, '-port', '127.0.0.1:18060' `
        -WorkingDirectory $data -PassThru
    Set-Content -Path (Join-Path $data 'server.pid') -Value $p.Id
    foreach ($i in 1..120) { if (Test-Up) { return "started pid $($p.Id)" }; Start-Sleep -Milliseconds 500 }
    throw "server did not come up; see $log"
}

if ($Login) {
    $env:HOME = Join-Path $root 'home'
    $env:COOKIES_PATH = Join-Path $data 'cookies.json'
    Write-Host 'A browser window opens with a QR code; scan it with the Xiaohongshu app. Wait for the login-success line (can take minutes).'
    & $loginBin
    if (Test-Path $env:COOKIES_PATH) { chmod 600 $env:COOKIES_PATH; 'logged in' } else { throw 'NOT_LOGGED_IN: login window closed without saving cookies' }
    exit 0
}

if ($Start) { Start-Server; exit 0 }

if ($Stop) {
    $pidFile = Join-Path $data 'server.pid'
    if (Test-Path $pidFile) { Stop-Process -Id ([int](Get-Content $pidFile)) -ErrorAction SilentlyContinue; Remove-Item $pidFile }
    # Also catch a server started outside this script (e.g. by hand).
    Get-Process -Name 'xiaohongshu-mcp-darwin-arm64' -ErrorAction SilentlyContinue | Stop-Process -ErrorAction SilentlyContinue
    'stopped'; exit 0
}

$headers = @{ Accept = 'application/json, text/event-stream' }
$tok = Get-Token
if ($tok) { $headers.Authorization = "Bearer $tok" }

function Invoke-Rpc([hashtable]$body, [string]$session) {
    $h = $headers.Clone()
    if ($session) { $h['Mcp-Session-Id'] = $session }
    $json = $body | ConvertTo-Json -Depth 10 -Compress
    $r = Invoke-WebRequest -NoProxy -Uri $Endpoint -Method Post -Headers $h -ContentType 'application/json' -Body $json -TimeoutSec 180
    $text = [string]$r.Content
    if ($text -match '(?m)^data:') { $text = (($text -split "`n") | Where-Object { $_ -like 'data:*' } | Select-Object -Last 1).Substring(5) }
    [pscustomobject]@{ Session = ($r.Headers['Mcp-Session-Id'] | Select-Object -First 1); Body = $(if ($text.Trim()) { $text | ConvertFrom-Json } else { $null }) }
}

# On-demand: start the server if it is not up. It keeps running afterwards where the caller's
# environment allows (plain terminal, scheduled task); inside Claude Code's Bash tool it dies with the command.
if (-not (Test-Net)) { throw 'NETWORK_DOWN: cannot reach www.xiaohongshu.com (TLS/connection failed). Check the proxy or VPN mode; do not retry until it is fixed.' }
if (-not (Test-Up)) { [Console]::Error.WriteLine((Start-Server)) }
$init = Invoke-Rpc @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; params = @{ protocolVersion = '2025-03-26'; capabilities = @{}; clientInfo = @{ name = 'aaa-xhs'; version = '1' } } } $null
$sid = $init.Session
$null = Invoke-Rpc @{ jsonrpc = '2.0'; method = 'notifications/initialized' } $sid

switch ($PSCmdlet.ParameterSetName) {
    'Search' { $name = 'search_feeds'; $args2 = @{ keyword = $Search } }
    'Detail' { $name = 'get_feed_detail'; $args2 = @{ feed_id = $FeedId; xsec_token = $XsecToken } }
    default  { $name = 'check_login_status'; $args2 = @{} }
}
$res = Invoke-Rpc @{ jsonrpc = '2.0'; id = 2; method = 'tools/call'; params = @{ name = $name; arguments = $args2 } } $sid
if ($res.Body.error) { throw ('SERVER_FAILED: ' + ($res.Body.error | ConvertTo-Json -Depth 5 -Compress)) }
$texts = @($res.Body.result.content | Where-Object { $_.type -eq 'text' } | ForEach-Object { $_.text })
$joined = $texts -join ''
if ($res.Body.result.isError -or $joined -match 'ERR_CONNECTION|ERR_NAME_NOT_RESOLVED|ERR_TIMED_OUT') {
    if ($joined -match 'ERR_CONNECTION|ERR_NAME_NOT_RESOLVED|ERR_TIMED_OUT') { throw "NETWORK_DOWN: the server's browser could not load Xiaohongshu ($($Matches[0])). Check proxy/VPN." }
    if ($joined -match '(?i)login|\u767b\u5f55') { throw "NOT_LOGGED_IN: $joined" }
    throw "SERVER_FAILED: $joined"
}
if ($name -ne 'search_feeds') { $texts; exit 0 }
# Compact search output: id, xsec_token, title, author, likes. Falls back to raw text if the shape differs.
try {
    # -AsHashtable: the payload has both "nickname" and "nickName", which plain ConvertFrom-Json rejects as duplicates.
    $obj = ($texts -join '') | ConvertFrom-Json -AsHashtable
    $feeds = @($obj['feeds']) | Where-Object { $_['noteCard'] } | Select-Object -First $Limit
    ConvertTo-Json -Depth 4 -InputObject @($feeds | ForEach-Object {
        $c = $_['noteCard']
        [ordered]@{
            id = $_['id']; xsec_token = $_['xsecToken']
            title = $c['displayTitle']; author = $c['user']['nickname']
            likes = $c['interactInfo']['likedCount']; collects = $c['interactInfo']['collectedCount']
            url = "https://www.xiaohongshu.com/explore/$($_['id'])?xsec_token=$($_['xsecToken'])"
        }
    })
} catch { $texts }
