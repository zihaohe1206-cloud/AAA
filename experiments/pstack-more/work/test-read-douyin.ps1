[CmdletBinding()]
param([ValidateSet('baseline', 'tools')] [string] $Copy = 'tools')

$ErrorActionPreference = 'Stop'
$reader = Join-Path $PSScriptRoot "$Copy/read-douyin.ps1"
$savedPost = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'fixtures/post.json') -Encoding UTF8 -Raw | ConvertFrom-Json
$cli = Join-Path $PSScriptRoot "$Copy/douyin/node_modules/agent-browser/bin/agent-browser.js"
if (!(Test-Path -LiteralPath $cli)) {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $cli) | Out-Null
    Set-Content -LiteralPath $cli -Encoding ASCII -Value '// Presence check only. The harness intercepts node.'
}
$tmp = (New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot 'tmp')).FullName
$env:TEMP = $tmp
$env:TMP = $tmp

# Stub only the browser CLI. Run the actual URL validation, loop, and result handling.
function node {
    if ($args[-2] -eq 'open') {
        $opened.Add([string] $args[-1])
    } elseif ($args -contains 'eval') {
        @{
            success = $true
            data = @{ result = @{ url = $savedPost.FinalUrl; kind = $savedPost.Kind; title = $savedPost.Title; caption = $savedPost.Caption } }
        } | ConvertTo-Json -Depth 4 -Compress
    } elseif ($args[-1] -ne 'close') {
        throw 'Unexpected browser CLI operation'
    }
}

$failures = 0
foreach ($case in @(
    @{ Name = 'valid post'; Before = @(); Warn = $false }
    @{ Name = 'foreign URL followed by valid post'; Before = @('https://example.org/note/1'); Warn = $true }
    @{ Name = 'malformed URL followed by valid post'; Before = @('https://'); Warn = $true }
)) {
    $opened = [Collections.Generic.List[string]]::new()
    $warning = @()
    try {
        $rows = @(& $reader -Url ($case.Before + $savedPost.Url) -Browser 'fixture-browser' -Tries 1 -WarningVariable warning -WarningAction SilentlyContinue)
        if ($rows.Count -ne 1 -or !$rows[0].Ok -or $rows[0].FinalUrl -cne $savedPost.FinalUrl -or $rows[0].Caption -cne $savedPost.Caption) {
            throw 'Expected the saved post as the only result'
        }
        if ($opened.Count -ne 1 -or $opened[0] -cne $savedPost.Url) {
            throw "Expected only the valid post to open, got: $($opened -join ', ')"
        }
        if ($case.Warn -and (@($warning).Count -ne 1 -or [string] $warning[0] -notlike "*$($case.Before[0])*")) {
            throw 'Expected a warning naming the skipped URL'
        }
        if (!$case.Warn -and @($warning).Count) { throw 'Unexpected warning for a valid URL' }
        "PASS $($case.Name) | opened=$($opened.Count) | warnings=$(@($warning).Count)"
    } catch {
        $failures++
        $message = if ($_.Exception.ErrorRecord -and $_.Exception.InnerException) { $_.Exception.InnerException.GetType().FullName } else { $_.Exception.Message }
        "FAIL $($case.Name) | opened=$($opened.Count) | $message"
    }
}
exit $failures
