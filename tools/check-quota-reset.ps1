#Requires -Version 7
# Zero-token quota reset watcher: checks (1) local weekly quota jumps via quota.ps1 and (2) AIHOT/V2EX reset announcements.
# Converts US/UTC timestamps to the local computer timezone and writes a 30-min timed event to macOS Calendar + optional toast.
# Keep ASCII.
[CmdletBinding()]
param(
    [string] $Root,
    [string] $CalendarName = '',
    [string] $StateFile = '',
    [int] $MinJump = 20,
    [switch] $SkipQuota,
    [switch] $SkipFeeds,
    [switch] $NoNotify,
    [switch] $DryRun,
    [string] $FixtureFeedsJson = ''
)

$ErrorActionPreference = 'Stop'
if (!$Root) { $Root = Split-Path $PSScriptRoot -Parent }
if (!$StateFile) { $StateFile = Join-Path $Root '.agent/quota-reset-state.json' }
$toolsDir = Join-Path $Root 'tools'

function Get-IanaTimeZone([string] $Abbr) {
    switch ($Abbr.ToUpperInvariant()) {
        'PT'  { return [TimeZoneInfo]::FindSystemTimeZoneById('America/Los_Angeles') }
        'PST' { return [TimeZoneInfo]::CreateCustomTimeZone('PST', [TimeSpan]::FromHours(-8), 'PST', 'PST') }
        'PDT' { return [TimeZoneInfo]::CreateCustomTimeZone('PDT', [TimeSpan]::FromHours(-7), 'PDT', 'PDT') }
        'ET'  { return [TimeZoneInfo]::FindSystemTimeZoneById('America/New_York') }
        'EST' { return [TimeZoneInfo]::CreateCustomTimeZone('EST', [TimeSpan]::FromHours(-5), 'EST', 'EST') }
        'EDT' { return [TimeZoneInfo]::CreateCustomTimeZone('EDT', [TimeSpan]::FromHours(-4), 'EDT', 'EDT') }
        'CT'  { return [TimeZoneInfo]::FindSystemTimeZoneById('America/Chicago') }
        'CST' { return [TimeZoneInfo]::CreateCustomTimeZone('CST-US', [TimeSpan]::FromHours(-6), 'CST-US', 'CST-US') }
        'CDT' { return [TimeZoneInfo]::CreateCustomTimeZone('CDT', [TimeSpan]::FromHours(-5), 'CDT', 'CDT') }
        'UTC' { return [TimeZoneInfo]::Utc }
        'GMT' { return [TimeZoneInfo]::Utc }
        default { return $null }
    }
}

function Resolve-ResetTimeOffset([string] $Text, [DateTimeOffset] $FallbackUtc) {
    # Look for explicit US/UTC clock time like "9am PT", "12:30 PM EST", "18:00 UTC", optionally prefixed by "Dec 7" or "YYYY-MM-DD".
    $m = [regex]::Match($Text, '(?i)(?:(\d{4}-\d{2}-\d{2})|(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s+(\d{1,2}))?(?:\s*(?:at|@|,)?\s*)(\d{1,2})(?::(\d{2}))?\s*(am|pm)?\s*(PST|PDT|PT|EST|EDT|ET|CST|CDT|CT|UTC|GMT)\b')
    if ($m.Success) {
        $tz = Get-IanaTimeZone $m.Groups[7].Value
        if ($tz) {
            $refInTz = [TimeZoneInfo]::ConvertTime($FallbackUtc, $tz)
            $year = $refInTz.Year; $month = $refInTz.Month; $day = $refInTz.Day
            if ($m.Groups[1].Success) {
                $d = [datetime]::ParseExact($m.Groups[1].Value, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
                $year = $d.Year; $month = $d.Month; $day = $d.Day
            } elseif ($m.Groups[2].Success -and $m.Groups[3].Success) {
                $d = [datetime]::ParseExact("$($m.Groups[2].Value) $($m.Groups[3].Value) $year", 'MMM d yyyy', [Globalization.CultureInfo]::InvariantCulture)
                $month = $d.Month; $day = $d.Day
            }
            $hour = [int]$m.Groups[4].Value
            $min = if ($m.Groups[5].Success) { [int]$m.Groups[5].Value } else { 0 }
            $ampm = $m.Groups[6].Value.ToLowerInvariant()
            if ($ampm -eq 'pm' -and $hour -lt 12) { $hour += 12 }
            elseif ($ampm -eq 'am' -and $hour -eq 12) { $hour = 0 }
            if ($hour -ge 0 -and $hour -le 23 -and $min -ge 0 -and $min -le 59) {
                $localWall = [datetime]::new($year, $month, $day, $hour, $min, 0, [DateTimeKind]::Unspecified)
                $offset = $tz.GetUtcOffset($localWall)
                $dto = [DateTimeOffset]::new($localWall, $offset)
                return [pscustomobject]@{
                    TimeOffset = $dto
                    SourceNote = "$($m.Value.Trim())"
                }
            }
        }
    }
    return [pscustomobject]@{
        TimeOffset = $FallbackUtc
        SourceNote = "published $($FallbackUtc.ToUniversalTime().ToString('yyyy-MM-dd HH:mm')) UTC"
    }
}

function Test-IsQuotaResetNews([string] $Text) {
    $hasVendor = $Text -match '(?i)\b(antigravity|agy|gemini|google|codex|openai|claude|anthropic)\b'
    if (!$hasVendor) { return $false }
    $zhReset = "($([char]0x91CD)$([char]0x7F6E)$([char]0x989D)$([char]0x5EA6)|$([char]0x989D)$([char]0x5EA6)$([char]0x91CD)$([char]0x7F6E)|$([char]0x5237)$([char]0x65B0)$([char]0x989D)$([char]0x5EA6)|$([char]0x5468)$([char]0x989D)$([char]0x5EA6).*($([char]0x91CD)$([char]0x7F6E)|$([char]0x5237)$([char]0x65B0)))"
    $enReset = '(?i)(\b(quota|usage|weekly\s+limit|rate\s+limit)\s+(reset|refresh|refill)\b|\bbanked\s+reset\b|\breset(ting|s)?\s+(everyone|all\s+users|your|weekly|gemini|codex|claude).{0,25}(quota|limit|usage)\b)'
    return ($Text -match $enReset) -or ($Text -match $zhReset)
}

# Load state
$state = [ordered]@{ lastWeek = @{}; seenKeys = @() }
if (Test-Path -LiteralPath $StateFile) {
    try {
        $raw = Get-Content -LiteralPath $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashtable
        if ($raw.lastWeek) { $state.lastWeek = $raw.lastWeek }
        if ($raw.seenKeys) { $state.seenKeys = @($raw.seenKeys) }
    } catch {}
}
$seenSet = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
foreach ($k in $state.seenKeys) { [void]$seenSet.Add([string]$k) }

$events = [Collections.Generic.List[object]]::new()

# 1. Local weekly quota jump check
if (!$SkipQuota) {
    try {
        $qRaw = & pwsh -NoProfile -File (Join-Path $toolsDir 'quota.ps1') -NoAgyTier -Json | Out-String
        $rows = @($qRaw | ConvertFrom-Json)
        foreach ($r in $rows) {
            if ($r.subscribed -ne $true -or $null -eq $r.week) { continue }
            $ag = [string]$r.agent
            $curW = [int]$r.week
            if ($state.lastWeek.ContainsKey($ag)) {
                $prevW = [int]$state.lastWeek[$ag]
                $jump = $curW - $prevW
                if ($jump -ge $MinJump) {
                    $nowLocal = [DateTimeOffset]::Now
                    $ekey = "local-jump-$ag-$($nowLocal.ToString('yyyyMMdd-HH'))"
                    if ($seenSet.Add($ekey)) {
                        $events.Add([pscustomobject]@{
                            Key   = $ekey
                            Title = "[Quota Reset] $ag weekly $prevW% -> $curW%"
                            Start = $nowLocal
                            Desc  = "Detected local weekly quota jump for $ag ($prevW% -> $curW%, +$jump pp) at $($nowLocal.ToString('yyyy-MM-dd HH:mm zzz'))."
                            Link  = ''
                        })
                    }
                }
            }
            $state.lastWeek[$ag] = $curW
        }
    } catch {
        Write-Warning "quota check skipped: $($_.Exception.Message)"
    }
}

# 2. External reset announcements (AIHOT + V2EX, 0 token)
if (!$SkipFeeds) {
    $feedItems = [Collections.Generic.List[object]]::new()
    if ($FixtureFeedsJson -and (Test-Path -LiteralPath $FixtureFeedsJson)) {
        foreach ($it in @(Get-Content -LiteralPath $FixtureFeedsJson -Raw -Encoding UTF8 | ConvertFrom-Json)) { $feedItems.Add($it) }
    } else {
        try {
            $resp = Invoke-RestMethod -Uri 'https://aihot.news/api/v1/items?limit=30' -TimeoutSec 12 -Headers @{ 'User-Agent' = 'AAA-quota-watcher/1.0' }
            $arr = if ($resp -is [array]) { $resp } elseif ($resp.items) { $resp.items } elseif ($resp.data) { $resp.data } else { @() }
            foreach ($it in $arr) {
                $url = if ($it.links -and $it.links.original) { [string]$it.links.original } elseif ($it.url) { [string]$it.url } else { '' }
                $pub = if ($it.publishedAt) { [DateTimeOffset]::Parse([string]$it.publishedAt) } else { [DateTimeOffset]::UtcNow }
                $feedItems.Add([pscustomobject]@{
                    id = "aihot-$($it.id)"; title = [string]$it.title; summary = [string]$it.summary; url = $url; publishedUtc = $pub.ToUniversalTime().ToString('o')
                })
            }
        } catch { Write-Warning "AIHOT fetch skipped: $($_.Exception.Message)" }

        try {
            $v2 = Invoke-RestMethod -Uri 'https://www.v2ex.com/api/topics/latest.json' -TimeoutSec 12 -Headers @{ 'User-Agent' = 'AAA-quota-watcher/1.0' }
            foreach ($t in @($v2 | Select-Object -First 30)) {
                $pub = [DateTimeOffset]::FromUnixTimeSeconds([long]$t.created)
                $feedItems.Add([pscustomobject]@{
                    id = "v2ex-$($t.id)"; title = [string]$t.title; summary = ([string]$t.content).Substring(0, [math]::Min(300, ([string]$t.content).Length)); url = [string]$t.url; publishedUtc = $pub.ToUniversalTime().ToString('o')
                })
            }
        } catch { Write-Warning "V2EX fetch skipped: $($_.Exception.Message)" }
    }

    foreach ($fi in $feedItems) {
        $ekey = [string]$fi.id
        if ($seenSet.Contains($ekey)) { continue }
        $blob = "$($fi.title) $($fi.summary)"
        if (!(Test-IsQuotaResetNews $blob)) { continue }
        $pubDto = if ($fi.publishedUtc -is [DateTimeOffset]) { $fi.publishedUtc }
            elseif ($fi.publishedUtc -is [datetime]) { [DateTimeOffset]::new([datetime]::SpecifyKind($fi.publishedUtc, [DateTimeKind]::Utc)) }
            else { [DateTimeOffset]::Parse([string]$fi.publishedUtc, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AssumeUniversal) }
        $resolved = Resolve-ResetTimeOffset $blob $pubDto
        $localDto = [TimeZoneInfo]::ConvertTime($resolved.TimeOffset, [TimeZoneInfo]::Local)
        [void]$seenSet.Add($ekey)
        $events.Add([pscustomobject]@{
            Key   = $ekey
            Title = "[Quota Reset] $($fi.title)"
            Start = $localDto
            Desc  = "Source time: $($resolved.SourceNote)`nLocal time ($([TimeZoneInfo]::Local.Id)): $($localDto.ToString('yyyy-MM-dd HH:mm zzz'))`nURL: $($fi.url)`n$($fi.summary)"
            Link  = [string]$fi.url
        })
    }
}

$results = [Collections.Generic.List[object]]::new()
foreach ($ev in $events) {
    $calParams = @{
        Title           = $ev.Title
        StartTime       = $ev.Start.ToString('o')
        DurationMinutes = 30
        Description     = $ev.Desc
        EventKey        = $ev.Key
    }
    if ($CalendarName) { $calParams.CalendarName = $CalendarName }
    if ($DryRun) { $calParams.DryRun = $true }
    $calOut = & (Join-Path $toolsDir 'calendar.ps1') @calParams
    $results.Add([pscustomobject]@{ Key = $ev.Key; Title = $ev.Title; LocalStart = $ev.Start.ToString('yyyy-MM-dd HH:mm zzz'); CalendarResult = $calOut })

    if (!$DryRun -and !$NoNotify) {
        $h = [DateTimeOffset]::Now.Hour
        if ($h -ge 7 -and $h -lt 23) {
            $nArgs = @('-NoProfile', '-File', (Join-Path $toolsDir 'notify.ps1'), '-Title', $ev.Title, '-Message', "Local reset time: $($ev.Start.ToString('yyyy-MM-dd HH:mm'))")
            if ($ev.Link) { $nArgs += @('-Link', $ev.Link) }
            & pwsh @nArgs | Out-Null
        }
    }
}

if (!$DryRun) {
    $dir = Split-Path $StateFile -Parent
    if ($dir -and !(Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    $state.seenKeys = @($seenSet | Select-Object -Last 200)
    $state | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $StateFile -Encoding UTF8
}

$results
