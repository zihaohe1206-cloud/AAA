# Register, inspect or remove the Windows scheduled task that runs tools/heartbeat.ps1. Keep ASCII (5.1 and 7).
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
$pwsh = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\pwsh.exe'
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
