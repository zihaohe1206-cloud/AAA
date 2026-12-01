# Register, inspect or remove the scheduled job that runs tools/heartbeat.ps1: a Windows scheduled task, or a launchd
# agent on macOS (branch below; -DryRun checked on a real Mac 2026-12-01, -Install not yet). Keep ASCII (5.1 and 7).
#   ./tools/schedule.ps1                 status: is the task registered, last/next run, last result
#   ./tools/schedule.ps1 -Install -DryRun   print what would be registered, change nothing
#   ./tools/schedule.ps1 -Install        register (current user, only while logged on, no admin, no password)
#   ./tools/schedule.ps1 -Uninstall      remove it
# Registering is a standing change to the user's machine: an agent runs -Install only after the user said yes in chat.
# Settings and why (2026-11-29 research, experiments/personal-agent/RESULT.md):
#   - Every -Every minutes from midnight plus at logon; heartbeat.ps1 itself decides if anything is due, so idle ticks cost
#     no tokens. The Codex app's own automations skip runs while the app is closed and never catch up; this does.
#   - StartWhenAvailable: a tick missed while the PC slept runs when it wakes. No WakeToRun: the PC is not woken up.
#   - Interactive logon only: "run whether logged on or not" runs in session 0, where the agent CLIs lose their logins.
#   - Battery allowed; IgnoreNew if a tick is still running; 3 h limit per tick.
#   - conhost --headless keeps a console window from flashing up every 30 minutes.
[CmdletBinding()]
param(
    [switch] $Install, [switch] $Uninstall, [switch] $DryRun,
    [ValidateRange(10, 240)] [int] $Every = 30,
    [string] $TaskName = 'AAA heartbeat'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
. (Join-Path $PSScriptRoot 'platform.ps1')

if ((Get-AaaPlatform) -eq 'mac') {
    # macOS: a per-user launchd agent in ~/Library/LaunchAgents, the counterpart of the logged-on-only Windows task.
    # StartInterval ticks while logged in; a tick missed during sleep runs once on wake. RunAtLoad covers logon.
    # launchd hands jobs a bare PATH, so the PATH at install time is written into the plist (agy, git, brew tools).
    # Written 2026-12-01 without a Mac; -DryRun verified on a Mac the same day. Record the first real -Install in CATALOG.md.
    $label = 'com.aaa.' + (($TaskName.ToLower() -replace '^aaa\s*', '') -replace '[^a-z0-9]+', '-').Trim('-')
    $plist = Join-Path $HOME "Library/LaunchAgents/$label.plist"
    $uid = if ($env:AAA_PLATFORM) { '501' } else { (& id -u).Trim() }   # forced platform = test on Windows, no id
    function ConvertTo-XmlText([string] $s) { [Security.SecurityElement]::Escape($s) }
    if ($Uninstall) {
        if (Test-Path -LiteralPath $plist) {
            & launchctl bootout "gui/$uid/$label" 2>$null
            Remove-Item -LiteralPath $plist
            "removed '$label'"
        } else { "'$label' is not registered" }
        return
    }
    if ($Install) {
        # pwsh puts its own versioned dir ($PSHOME, e.g. /opt/homebrew/Cellar/powershell/7.7.0/libexec) first on PATH,
        # so Get-Command finds that copy and the plist breaks on the next 'brew upgrade'. Prefer the stable brew symlink
        # and drop $PSHOME from the saved PATH (first real Mac run, 2026-12-01).
        $pwshPath = @('/opt/homebrew/bin/pwsh', '/usr/local/bin/pwsh') | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if (!$pwshPath) { $pwshPath = (Get-Command pwsh -ErrorAction Stop).Source }
        $jobPath = (($env:PATH -split ':') | Where-Object { $_ -and $_.TrimEnd('/') -ne $PSHOME.TrimEnd('/') }) -join ':'
        $argsXml = (@($pwshPath, '-NoProfile', '-NonInteractive', '-File', (Join-Path $PSScriptRoot 'heartbeat.ps1')) |
            ForEach-Object { "    <string>$(ConvertTo-XmlText $_)</string>" }) -join "`n"
        $logFile = Join-Path $root '.tmp/heartbeat-launchd.log'
        $xml = @"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key>
  <array>
$argsXml
  </array>
  <key>WorkingDirectory</key><string>$(ConvertTo-XmlText $root)</string>
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>$(ConvertTo-XmlText $jobPath)</string></dict>
  <key>StartInterval</key><integer>$($Every * 60)</integer>
  <key>RunAtLoad</key><true/>
  <key>ProcessType</key><string>Background</string>
  <key>StandardOutPath</key><string>$(ConvertTo-XmlText $logFile)</string>
  <key>StandardErrorPath</key><string>$(ConvertTo-XmlText $logFile)</string>
</dict>
</plist>
"@
        if ($DryRun) { [pscustomobject]@{ Label = $label; Plist = $plist; Domain = "gui/$uid"; Repeat = "every $Every min, and at logon" }; $xml; return }
        $null = New-Item -ItemType Directory -Force -Path (Split-Path $plist -Parent), (Split-Path $logFile -Parent)
        [IO.File]::WriteAllText($plist, $xml)
        & launchctl bootout "gui/$uid/$label" 2>$null
        & launchctl bootstrap "gui/$uid" $plist
        if ($LASTEXITCODE) { throw "launchctl bootstrap failed ($LASTEXITCODE)" }
        "registered '$label': every $Every min and at logon"
    }
    if (!(Test-Path -LiteralPath $plist)) { "'$label' is not registered (./tools/schedule.ps1 -Install)"; return }
    $info = (& launchctl print "gui/$uid/$label" 2>&1) -join "`n"
    [pscustomobject]@{
        TaskName = $label
        State = if ($info -match '(?m)^\s*state = (.+)$') { $Matches[1] } else { 'not loaded' }
        LastResult = if ($info -match '(?m)^\s*last exit code = (.+)$') { $Matches[1] } else { '' }
        Plist = $plist
    }
    return
}

$pwsh =Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\pwsh.exe'
if (!(Test-Path -LiteralPath $pwsh)) { $pwsh = (Get-Command pwsh -ErrorAction Stop).Source }
$heartbeat = Join-Path $PSScriptRoot 'heartbeat.ps1'

if ($Uninstall) {
    if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
        "removed '$TaskName'"
    } else { "'$TaskName' is not registered" }
    return
}

if ($Install) {
    $arg = "--headless `"$pwsh`" -NoProfile -NonInteractive -File `"$heartbeat`""
    $action = New-ScheduledTaskAction -Execute (Join-Path $env:SystemRoot 'System32\conhost.exe') -Argument $arg -WorkingDirectory $root
    $user = "$env:USERDOMAIN\$env:USERNAME"
    $triggers = @(
        (New-ScheduledTaskTrigger -Once -At (Get-Date).Date -RepetitionInterval (New-TimeSpan -Minutes $Every)),
        (New-ScheduledTaskTrigger -AtLogOn -User $user)
    )
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
        -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Hours 3)
    $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
    if ($DryRun) {
        [pscustomobject]@{
            TaskName = $TaskName; User = $user; Execute = $action.Execute; Arguments = $action.Arguments; WorkingDirectory = $root
            Repeat = "every $Every min from $((Get-Date).Date.ToString('yyyy-MM-dd HH:mm')), and at logon"
            StartWhenAvailable = $settings.StartWhenAvailable; WakeToRun = $settings.WakeToRun; LogonType = 'Interactive'
        }
        return
    }
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $triggers -Settings $settings -Principal $principal `
        -Description "Personal-agent heartbeat for $root (tools/heartbeat.ps1). Remove with tools/schedule.ps1 -Uninstall." -Force | Out-Null
    "registered '$TaskName': every $Every min and at logon"
}

$t = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
if (!$t) { "'$TaskName' is not registered (./tools/schedule.ps1 -Install)"; return }
$i = $t | Get-ScheduledTaskInfo
[pscustomobject]@{ TaskName = $TaskName; State = $t.State; LastRun = $i.LastRunTime; LastResult = $i.LastTaskResult; NextRun = $i.NextRunTime }
