#Requires -Version 7
# Unit tests for tools/calendar.ps1 and tools/check-quota-reset.ps1 (all -DryRun; never touches real Calendar). Keep ASCII.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$calScript = Join-Path $PSScriptRoot 'calendar.ps1'
$qrScript = Join-Path $PSScriptRoot 'check-quota-reset.ps1'
$script:fail = 0
function Check($Name, [bool] $Ok) { "$(if ($Ok) { 'PASS' } else { $script:fail++; 'FAIL' }) $Name" }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("aaa-cal-test-" + [guid]::NewGuid())
New-Item -ItemType Directory -Force $tmp | Out-Null
try {
    # 1. calendar.ps1 converts US PST (-08:00) to local computer timezone accurately and emits non-all-day AppleScript
    $srcDto = [DateTimeOffset]::Parse('2026-12-06T09:00:00-08:00')
    $expLocal = [TimeZoneInfo]::ConvertTime($srcDto, [TimeZoneInfo]::Local)
    $r1 = & $calScript -Title 'Codex Reset' -StartTime '2026-12-06T09:00:00-08:00' -DurationMinutes 30 -EventKey 'test-key-1' -DryRun
    Check 'calendar.ps1 converts PST to local timezone' ($r1.LocalStart -eq $expLocal.ToString('yyyy-MM-dd HH:mm:ss zzz'))
    Check 'calendar.ps1 sets 30-min duration' ($r1.LocalEnd -eq $expLocal.AddMinutes(30).ToString('yyyy-MM-dd HH:mm:ss zzz'))
    Check 'calendar.ps1 generates timed (allday event:false) AppleScript' ($r1.Script -match 'allday event:false')
    Check 'calendar.ps1 embeds idempotent EventKey marker' ($r1.Script -match '\[AAA-KEY:test-key-1\]')

    # 2. check-quota-reset.ps1 parses US time expressions and filters non-reset posts
    $zhTitle = "Antigravity $([char]0x5168)$([char]0x5458)$([char]0x91CD)$([char]0x7F6E)$([char]0x989D)$([char]0x5EA6)"
    $fixture = @(
        @{
            id = 'fix-1'
            title = 'OpenAI Codex weekly quota reset scheduled'
            summary = 'We are resetting weekly quota for all Plus/Pro users on Dec 7 at 9am PST.'
            url = 'https://example.com/codex-reset'
            publishedUtc = '2026-12-06T12:00:00Z'
        },
        @{
            id = 'fix-2'
            title = $zhTitle
            summary = 'Gemini 5M WAU milestone'
            url = 'https://example.com/agy-reset'
            publishedUtc = '2026-12-06T02:00:00Z'
        },
        @{
            id = 'fix-3'
            title = 'Claude Code new model release'
            summary = 'Just a regular release note with no reset mentioned.'
            url = 'https://example.com/noise'
            publishedUtc = '2026-12-06T05:00:00Z'
        }
    )
    $fixFile = Join-Path $tmp 'feeds.json'
    $stateFile = Join-Path $tmp 'state.json'
    $fixture | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $fixFile -Encoding UTF8

    $hits = @(& $qrScript -Root $root -StateFile $stateFile -SkipQuota -FixtureFeedsJson $fixFile -DryRun)
    Check 'matcher catches exactly 2 reset items and ignores noise' ($hits.Count -eq 2)

    $exp1 = [TimeZoneInfo]::ConvertTime([DateTimeOffset]::Parse('2026-12-07T09:00:00-08:00'), [TimeZoneInfo]::Local).ToString('yyyy-MM-dd HH:mm zzz')
    $exp2 = [TimeZoneInfo]::ConvertTime([DateTimeOffset]::Parse('2026-12-06T02:00:00Z'), [TimeZoneInfo]::Local).ToString('yyyy-MM-dd HH:mm zzz')
    Check 'US Dec 7 9am PST converted to exact local clock' ($hits[0].LocalStart -eq $exp1)
    Check 'Fallback publishedUtc converted to exact local clock' ($hits[1].LocalStart -eq $exp2)
} finally {
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
}
if ($script:fail) { throw "$script:fail failed" }
