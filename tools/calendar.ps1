# Add a timed (non-all-day) event to macOS Calendar.app, converting any timezone input to the local machine timezone. Keep ASCII.
# Usage:
#   pwsh -NoProfile -File tools/calendar.ps1 -Title "..." -StartTime "2026-12-06T09:00:00-08:00" [-DurationMinutes 30] [-CalendarName "Personal"] [-Description "..."] [-EventKey "id"] [-DryRun]
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Title,
    [Parameter(Mandatory)] [string] $StartTime,
    [ValidateRange(5, 720)] [int] $DurationMinutes = 30,
    [string] $CalendarName = '',
    [string] $Description = '',
    [string] $EventKey = '',
    [switch] $DryRun
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'platform.ps1')

# Default calendar name in Chinese macOS is U+4E2A U+4EBA ("Personal"), kept ASCII via [char] literals for 5.1 safety.
$defaultZhCal = ([string][char]0x4E2A) + ([string][char]0x4EBA)
if ([string]::IsNullOrWhiteSpace($CalendarName)) { $CalendarName = $defaultZhCal }

$parsed = [DateTimeOffset]::Parse($StartTime, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind)
$localStart = [TimeZoneInfo]::ConvertTime($parsed, [TimeZoneInfo]::Local)
$localEnd = $localStart.AddMinutes($DurationMinutes)

$descFinal = $Description
if ($EventKey) {
    $marker = "[AAA-KEY:$EventKey]"
    if (!$descFinal.Contains($marker)) {
        $descFinal = if ($descFinal) { "$descFinal`n$marker" } else { $marker }
    }
}

function ConvertTo-AppleLiteral([string] $s) {
    '"' + ($s -replace '\\', '\\' -replace '"', '\"' -replace "`r", '' -replace "`n", '\n') + '"'
}

$sSec = ($localStart.Hour * 3600) + ($localStart.Minute * 60) + $localStart.Second
$eSec = ($localEnd.Hour * 3600) + ($localEnd.Minute * 60) + $localEnd.Second
$markerCheck = if ($EventKey) { "[AAA-KEY:$EventKey]" } else { '' }

$appleScript = @"
tell application "Calendar"
    set targetCal to missing value
    repeat with c in calendars
        if (name of c is $(ConvertTo-AppleLiteral $CalendarName)) or (name of c is "Personal") then
            set targetCal to c
            exit repeat
        end if
    end repeat
    if targetCal is missing value then
        error "Calendar not found: " & $(ConvertTo-AppleLiteral $CalendarName)
    end if
    set keyMarker to $(ConvertTo-AppleLiteral $markerCheck)
    if keyMarker is not "" then
        set existingMatches to (every event of targetCal whose description contains keyMarker)
        if (count of existingMatches) > 0 then
            return "EXISTS:" & (name of targetCal)
        end if
    end if
    set startDt to current date
    set day of startDt to 1
    set year of startDt to $($localStart.Year)
    set month of startDt to $($localStart.Month)
    set day of startDt to $($localStart.Day)
    set time of startDt to $sSec
    set endDt to current date
    set day of endDt to 1
    set year of endDt to $($localEnd.Year)
    set month of endDt to $($localEnd.Month)
    set day of endDt to $($localEnd.Day)
    set time of endDt to $eSec
    make new event at end of events of targetCal with properties {summary:$(ConvertTo-AppleLiteral $Title), start date:startDt, end date:endDt, allday event:false, description:$(ConvertTo-AppleLiteral $descFinal)}
    return "CREATED:" & (name of targetCal)
end tell
"@

$outObj = [pscustomobject]@{
    Calendar   = $CalendarName
    Title      = $Title
    LocalStart = $localStart.ToString('yyyy-MM-dd HH:mm:ss zzz')
    LocalEnd   = $localEnd.ToString('yyyy-MM-dd HH:mm:ss zzz')
    LocalTz    = [TimeZoneInfo]::Local.Id
    EventKey   = $EventKey
    Status     = 'dry-run'
}

if ($DryRun) {
    $outObj | Add-Member -NotePropertyName Script -NotePropertyValue $appleScript
    $outObj
    return
}

if ((Get-AaaPlatform) -ne 'mac') {
    $outObj.Status = 'skipped-non-mac'
    $outObj
    return
}

$res = ($appleScript | & osascript - 2>&1 | Out-String).Trim()
if ($LASTEXITCODE -ne 0) { throw "osascript calendar write failed: $res" }
$outObj.Status = $res
$outObj
