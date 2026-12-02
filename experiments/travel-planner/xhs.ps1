# Read-only Xiaohongshu access for every agent on this machine (keep ASCII).
# Talks to a local xiaohongshu-mcp server (github.com/xpzouying/xiaohongshu-mcp v2.8.0)
# and only exposes search / note detail / login check. Publish, comment, like are not wrapped.
#   pwsh experiments/travel-planner/xhs.ps1 -Start              # start server (headless) if not running
#   pwsh experiments/travel-planner/xhs.ps1 -Status             # check_login_status
#   pwsh experiments/travel-planner/xhs.ps1 -Search 'keyword' [-Limit 10]
#   pwsh experiments/travel-planner/xhs.ps1 -FeedId <id> -XsecToken <token>
#   pwsh experiments/travel-planner/xhs.ps1 -Stop
# Login state, browser and cache live under upstream/ (git-ignored, never commit: public repo).
[CmdletBinding(DefaultParameterSetName = 'Status')]
param(
    [Parameter(ParameterSetName = 'Search', Mandatory)] [string]$Search,
    [Parameter(ParameterSetName = 'Search')] [int]$Limit = 10,
    [Parameter(ParameterSetName = 'Detail', Mandatory)] [string]$FeedId,
    [Parameter(ParameterSetName = 'Detail', Mandatory)] [string]$XsecToken,
    [Parameter(ParameterSetName = 'Status')] [switch]$Status,
    [Parameter(ParameterSetName = 'Start')] [switch]$Start,
    [Parameter(ParameterSetName = 'Stop')] [switch]$Stop,
    [string]$Endpoint = 'http://127.0.0.1:18060/mcp'
)
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot 'upstream'
$bin = Join-Path $root 'xhs-mcp/xiaohongshu-mcp-darwin-arm64'
$data = Join-Path $root 'xhs-data'
$tokenFile = Join-Path $data 'auth-token.txt'

function Get-Token {
    if ($env:XHS_MCP_TOKEN) { return $env:XHS_MCP_TOKEN }
    if (Test-Path $tokenFile) { return (Get-Content -Raw $tokenFile).Trim() }
    return ''
}

function Test-Up {
    try { $null = Invoke-WebRequest -Uri ($Endpoint -replace '/mcp$', '/health') -TimeoutSec 3; return $true } catch { return $false }
}

if ($Start) {
    if (Test-Up) { 'already running'; exit 0 }
    if (-not (Test-Path $tokenFile)) {
        $t = -join ((1..32) | ForEach-Object { '{0:x}' -f (Get-Random -Maximum 16) })
        Set-Content -Path $tokenFile -Value $t -NoNewline
    }
    # HOME points inside the project so the bundled browser cache stays here (Go UserCacheDir on darwin uses HOME).
    $env:HOME = Join-Path $root 'xhs-home'
    $env:COOKIES_PATH = Join-Path $data 'cookies.json'
    $env:AUTH_TOKEN = Get-Token
    $log = Join-Path $data 'server.log'
    # perl setsid detaches the server from the caller's process group, so it survives when the agent's shell exits.
    $p = Start-Process -FilePath '/usr/bin/perl' -ArgumentList '-MPOSIX', '-e', 'POSIX::setsid();exec(@ARGV)', $bin, '-port', '127.0.0.1:18060' `
        -WorkingDirectory $data -RedirectStandardOutput $log -RedirectStandardError (Join-Path $data 'server.err') -PassThru
    Set-Content -Path (Join-Path $data 'server.pid') -Value $p.Id
    foreach ($i in 1..60) { if (Test-Up) { "started pid $($p.Id)"; exit 0 }; Start-Sleep -Seconds 1 }
    throw "server did not come up; see $log"
}

if ($Stop) {
    $pidFile = Join-Path $data 'server.pid'
    if (Test-Path $pidFile) { Stop-Process -Id ([int](Get-Content $pidFile)) -ErrorAction SilentlyContinue; Remove-Item $pidFile }
    'stopped'; exit 0
}

$headers = @{ Accept = 'application/json, text/event-stream' }
$tok = Get-Token
if ($tok) { $headers.Authorization = "Bearer $tok" }

function Invoke-Rpc([hashtable]$body, [string]$session) {
    $h = $headers.Clone()
    if ($session) { $h['Mcp-Session-Id'] = $session }
    $json = $body | ConvertTo-Json -Depth 10 -Compress
    $r = Invoke-WebRequest -Uri $Endpoint -Method Post -Headers $h -ContentType 'application/json' -Body $json -TimeoutSec 180
    $text = [string]$r.Content
    if ($text -match '(?m)^data:') { $text = (($text -split "`n") | Where-Object { $_ -like 'data:*' } | Select-Object -Last 1).Substring(5) }
    [pscustomobject]@{ Session = ($r.Headers['Mcp-Session-Id'] | Select-Object -First 1); Body = $(if ($text.Trim()) { $text | ConvertFrom-Json } else { $null }) }
}

if (-not (Test-Up)) { throw "xiaohongshu-mcp not running at $Endpoint; run: pwsh $PSCommandPath -Start" }
$init = Invoke-Rpc @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; params = @{ protocolVersion = '2025-03-26'; capabilities = @{}; clientInfo = @{ name = 'aaa-xhs'; version = '1' } } } $null
$sid = $init.Session
$null = Invoke-Rpc @{ jsonrpc = '2.0'; method = 'notifications/initialized' } $sid

switch ($PSCmdlet.ParameterSetName) {
    'Search' { $name = 'search_feeds'; $args2 = @{ keyword = $Search } }
    'Detail' { $name = 'get_feed_detail'; $args2 = @{ feed_id = $FeedId; xsec_token = $XsecToken } }
    default  { $name = 'check_login_status'; $args2 = @{} }
}
$res = Invoke-Rpc @{ jsonrpc = '2.0'; id = 2; method = 'tools/call'; params = @{ name = $name; arguments = $args2 } } $sid
if ($res.Body.error) { throw ($res.Body.error | ConvertTo-Json -Depth 5) }
$texts = @($res.Body.result.content | Where-Object { $_.type -eq 'text' } | ForEach-Object { $_.text })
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
