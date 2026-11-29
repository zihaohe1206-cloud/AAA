#Requires -Version 7
# Personal-agent tick: plain PowerShell decides whether anything is due and wakes an agent only then (no tokens otherwise).
#   pwsh -NoProfile -File tools/heartbeat.ps1          one tick (tools/schedule.ps1 registers it to run every 30 minutes)
#   pwsh -NoProfile -File tools/heartbeat.ps1 -Plan    print what is due and exit; wakes nothing, writes nothing
# Due work, in order, at most one job per tick:
#   1. daily  - today's report (Sydney date) when reports/<date>.html is missing and the local hour is >= -ReportHour,
#               or an unfinished daily job from an earlier tick today. Steps: sample, write, ledger, publish, commit, notify.
#   2. inbox  - the first unchecked "- [ ] ..." line in inbox.md. Steps: run, mark, commit, notify.
# Steps are checkpointed in .agent/state/<date>.json (git-ignored): a failed or interrupted job resumes at its first
# unfinished step on the next tick. A job gets at most -MaxAttempts agent runs per day, then waits for a human; the
# breakpoint goes to runs/<date>.md and the user gets one toast.
# The woken agent runs under tools/prompts/unattended.md (web reading and project files only: no push, install, messages,
# payments, settings, deletes, GPU) via tools/dispatch.ps1 -Unattended. This script commits only the paths that changed
# during the job (git commit -- <paths>) and never pushes. Agent = usable one with most 5h quota left (tools/quota.ps1).
# Why it looks like this: experiments/personal-agent/RESULT.md (Hermes wakeAgent pre-check, OpenClaw NO_REPLY,
# OpenDot per-step log, OpenAI Dots read-only-while-away). PowerShell 7 only, so Chinese literals are fine here.
# A job stops for the day after -MaxAttempts agent runs or -MaxFailures failed ticks (network down, publish refused),
# whichever comes first; only then does the user get a toast, so a flaky step does not ping every 30 minutes.
[CmdletBinding()]
param(
    [string] $Root,
    [DateTimeOffset] $Now = [DateTimeOffset]::UtcNow,
    [int] $ReportHour = 8,
    [int] $MaxAttempts = 2,
    [int] $MaxFailures = 3,
    # No toast between these local hours (the job still runs; the result waits in runs/ and the report).
    [int] $QuietFrom = 23, [int] $QuietTo = 7,
    [ValidateSet('', 'codex', 'claude', 'agy')] [string] $Agent = '',
    [switch] $Plan,
    [switch] $NoNotify
)
$ErrorActionPreference = 'Stop'
$nowPinned = $PSBoundParameters.ContainsKey('Now')
if (!$Root) { $Root = Split-Path $PSScriptRoot -Parent }
$Root = (Resolve-Path -LiteralPath $Root).Path
$tools = Join-Path $Root 'tools'
$agentDir = Join-Path $Root '.agent'
$tz = [TimeZoneInfo]::FindSystemTimeZoneById('AUS Eastern Standard Time')
$local = [TimeZoneInfo]::ConvertTime($Now, $tz)
$date = $local.ToString('yyyy-MM-dd')
$statePath = Join-Path $agentDir "state/$date.json"
$utf8 = [Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = $utf8   # git prints UTF-8 paths; the console default here is the ANSI code page
$git = @('-C', $Root, '-c', 'core.quotepath=false', '-c', 'core.hooksPath=NUL')   # no hooks: an agent could have planted one

function Write-Log([string] $Event, [hashtable] $Data = @{}) {
    if ($Plan) { return }
    $row = [ordered]@{ time = [DateTimeOffset]::UtcNow.ToString('o'); date = $date; event = $Event }
    foreach ($k in $Data.Keys) { $row[$k] = $Data[$k] }
    [IO.File]::AppendAllText((Join-Path $agentDir 'heartbeat.jsonl'), ($row | ConvertTo-Json -Compress -Depth 5) + "`n", $utf8)
}
function Read-State {
    if (Test-Path -LiteralPath $statePath) { return (Get-Content -Raw -LiteralPath $statePath | ConvertFrom-Json -AsHashtable) }
    @{ jobs = @{} }
}
function Save-State {
    if ($Plan) { return }
    [IO.File]::WriteAllText("$statePath.partial", ($state | ConvertTo-Json -Depth 8), $utf8)
    Move-Item -LiteralPath "$statePath.partial" -Destination $statePath -Force
}
function Get-Dirty {
    # Paths git sees as changed, deleted or untracked right now. -z: no quoting of spaces or Chinese; a rename or copy
    # entry is followed by its old path, which is listed too so the commit records the removal.
    $parts = (& git @git status --porcelain=v1 -z --untracked-files=all 2>$null | Out-String) -split "`0"
    $out = [Collections.Generic.List[string]]::new()
    for ($i = 0; $i -lt $parts.Count; $i++) {
        $e = $parts[$i]
        if ($e.Length -lt 4) { continue }
        $out.Add($e.Substring(3))
        if ($e[0] -in 'R', 'C') { $i++; if ($i -lt $parts.Count -and $parts[$i]) { $out.Add($parts[$i]) } }
    }
    @($out)
}
function Get-ProtectedHash {
    # Files this script itself executes or that steer git outside any sandbox. A woken agent must not change them:
    # tools/ (run after the agent by this script), .agents/ (skills), .git/hooks and .git/config (core.fsmonitor etc.).
    $h = [ordered]@{}
    $files = @(foreach ($d in 'tools', '.agents', '.git/hooks') { $p = Join-Path $Root $d; if (Test-Path -LiteralPath $p) { Get-ChildItem -LiteralPath $p -Recurse -File -Force } })
    $cfg = Join-Path $Root '.git/config'; if (Test-Path -LiteralPath $cfg) { $files += Get-Item -LiteralPath $cfg -Force }
    foreach ($f in $files) {
        if ($f.FullName -like '*\tools\video\.venv\*' -or $f.FullName -like '*\tools\video\.hf\*' -or $f.FullName -like '*\tools\image\*' -or $f.FullName -like '*\node_modules\*') { continue }
        $sha = [Security.Cryptography.SHA256]::Create()
        try { $h[$f.FullName.Substring($Root.Length + 1)] = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($f.FullName))) } finally { $sha.Dispose() }
    }
    $h
}
function Get-InboxItems {
    $p = Join-Path $Root 'inbox.md'
    if (!(Test-Path -LiteralPath $p)) { return @() }
    @([IO.File]::ReadAllLines($p, $utf8) | Where-Object { $_ -match '^\s*- \[ \] \S' } | ForEach-Object { ($_ -replace '^\s*- \[ \] ', '').Trim() })
}
function Format-Utc($Value) { ([DateTimeOffset] $Value).ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss') }
function Get-JobId([string] $Text) {
    $sha = [Security.Cryptography.SHA1]::Create()
    try { 'inbox-' + ([BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($Text))) -replace '-', '').Substring(0, 10).ToLower() } finally { $sha.Dispose() }
}

# ---- decide (no side effects) ----
$state = Read-State
$due = $null
$daily = $state.jobs['daily']
$reportFile = Join-Path $Root "reports/$date.html"
function Test-Blocked($j) { $j.attempts -ge $MaxAttempts -or $j.failures -ge $MaxFailures }
if ($daily -and !$daily.complete) {
    if (!(Test-Blocked $daily)) { $due = @{ id = 'daily'; kind = 'daily' } }
} elseif (!$daily -and !(Test-Path -LiteralPath $reportFile) -and $local.Hour -ge $ReportHour) {
    $due = @{ id = 'daily'; kind = 'daily' }
}
if (!$due) {
    foreach ($item in Get-InboxItems) {
        $id = Get-JobId $item
        $j = $state.jobs[$id]
        if ($j -and ($j.complete -or (Test-Blocked $j))) { continue }
        $due = @{ id = $id; kind = 'inbox'; task = $item }
        break
    }
}
if ($Plan) {
    [pscustomobject]@{ date = $date; localTime = $local.ToString('HH:mm'); due = $(if ($due) { $due.kind } else { 'nothing' }); id = $due.id; task = $due.task }
    return
}
New-Item -ItemType Directory -Force (Join-Path $agentDir 'state') | Out-Null
if (!$due) { Write-Log 'idle'; return }

# ---- lock: one tick at a time ----
$lock = Join-Path $agentDir 'heartbeat.lock'
if (Test-Path -LiteralPath $lock) {
    $l = $null
    try { $l = Get-Content -Raw -LiteralPath $lock | ConvertFrom-Json } catch { }   # unreadable lock: treat as stale
    $alive = if ($l) { Get-Process -Id $l.pid -ErrorAction SilentlyContinue | Where-Object ProcessName -eq 'pwsh' }
    if ($alive -and ([DateTimeOffset]::UtcNow - [DateTimeOffset] $l.started).TotalHours -lt 4) { Write-Log 'locked' @{ pid = $l.pid }; return }
}
[IO.File]::WriteAllText($lock, (@{ pid = $PID; started = [DateTimeOffset]::UtcNow.ToString('o') } | ConvertTo-Json -Compress), $utf8)

function Send-Toast([string] $Title, [string] $Message, [string] $Link = '') {
    if ($NoNotify) { return }
    $h = [TimeZoneInfo]::ConvertTime([DateTimeOffset]::UtcNow, $tz).Hour   # now, not the tick start: a job can run past 23:00
    if ($nowPinned) { $h = $local.Hour }   # tests pin the clock
    $quiet = if ($QuietFrom -gt $QuietTo) { $h -ge $QuietFrom -or $h -lt $QuietTo } else { $h -ge $QuietFrom -and $h -lt $QuietTo }
    if ($quiet) { Write-Log 'toast-quiet' @{ title = $Title }; return }
    $a = @('-NoProfile', '-File', (Join-Path $tools 'notify.ps1'), '-Title', $Title, '-Message', $Message)
    if ($Link) { $a += @('-Link', $Link) }
    & pwsh @a | Out-Null
}
function Select-Agent {
    if ($Agent) { return $Agent }
    $rows = & pwsh -NoProfile -File (Join-Path $tools 'quota.ps1') -Json | ConvertFrom-Json
    $best = @($rows | Where-Object usable | Sort-Object { [int] $_.'5h' } -Descending) | Select-Object -First 1
    if ($best) { $best.agent } else { $null }
}
function Invoke-Woken([hashtable] $Job, [string] $TaskPrompt, [string] $Check) {
    $who = Select-Agent
    if (!$who) { throw [System.OperationCanceledException]::new('no agent has usable quota (tools/quota.ps1)') }
    $Job.agent = $who
    $Job.attempts++
    Save-State
    $runDir = Join-Path $agentDir "runs/$date-$($Job.id)-$($Job.attempts)"
    New-Item -ItemType Directory -Force $runDir | Out-Null
    $promptFile = Join-Path $runDir 'prompt.md'
    $text = [IO.File]::ReadAllText((Join-Path $tools 'prompts/unattended.md'), $utf8) + "`n`n" + $TaskPrompt
    [IO.File]::WriteAllText($promptFile, $text, $utf8)
    $a = @('-NoProfile', '-File', (Join-Path $tools 'dispatch.ps1'), '-Agent', $who, '-Kind', 'design', '-PromptFile', $promptFile,
        '-Dir', $Root, '-Log', (Join-Path $runDir 'dispatch.jsonl'), '-Web', '-Unattended',
        '-ClaudeTools', 'Read,Write,Edit,Glob,Grep,WebFetch,WebSearch', '-MaxEffort', 'high')
    if ($Check) { $a += @('-Check', $Check) }
    $guardBefore = Get-ProtectedHash
    & pwsh @a | Out-Null
    $code = $LASTEXITCODE
    $guardAfter = Get-ProtectedHash
    $touched = @(@($guardBefore.Keys) + @($guardAfter.Keys) | Sort-Object -Unique | Where-Object { $guardBefore[$_] -ne $guardAfter[$_] })
    if ($touched) {
        # Stop before this script runs anything the agent may have rewritten; a human looks at it (no auto-revert).
        $Job.tampered = $touched
        $Job.failures = $MaxFailures
        Save-State
        throw "agent changed protected files, job stopped for a human: $($touched -join ', ')"
    }
    $logs = @(Get-ChildItem -LiteralPath $runDir -Filter 'agent-*.log' | Sort-Object LastWriteTime)
    $result = ''
    if ($logs) {
        # claude/agy print JSON (final text in .result); codex prints plain text that echoes the prompt first,
        # so template lines with <placeholders> are skipped and the last real RESULT line wins.
        $raw = [IO.File]::ReadAllText($logs[-1].FullName, $utf8)
        $text = $raw
        try { $j = $raw | ConvertFrom-Json -ErrorAction Stop; foreach ($k in 'result', 'response', 'text') { if ($j.$k -is [string]) { $text = $j.$k; break } } } catch { }
        $m = @([regex]::Matches($text, '(?m)^\s*RESULT:\s*(.+?)\s*$') | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -notmatch '<[^>]+>' })
        if ($m) { $result = $m[-1] }
    }
    $Job.result = $result
    Save-State
    if ($code -ne 0) { throw "dispatch exit $code ($who); log $runDir" }
    if ($result -like 'NOTHING*') { throw "agent did nothing: $result" }
}
function Invoke-Tool([string] $Script, [hashtable] $Params = @{}) {
    # Run a project script in-process and treat a non-zero exit as failure: `exit 1` inside & does not throw.
    $global:LASTEXITCODE = 0
    & (Join-Path $tools $Script) @Params | Out-Null
    if ($LASTEXITCODE) { throw "$Script exited $LASTEXITCODE" }
}
function Invoke-Step([hashtable] $Job, [string] $Name, [scriptblock] $Body) {
    if ($Job.steps[$Name] -eq 'done') { return }
    try {
        & $Body
        $Job.steps[$Name] = 'done'
        Save-State
        Write-Log 'step' @{ job = $Job.id; step = $Name }
    } catch {
        $Job.steps[$Name] = 'failed'
        $Job.error = "${Name}: $($_.Exception.Message)"
        Save-State
        throw
    }
}
function Add-Breakpoint([hashtable] $Job) {
    $runLog = Join-Path $Root "runs/$date.md"
    $left = @($Job.steps.Keys | Where-Object { $Job.steps[$_] -ne 'done' }) -join ', '
    $line = "`n## heartbeat breakpoint ($($local.ToString('HH:mm')) Sydney)`n`n- job ``$($Job.id)`` ($($Job.kind)), agent $($Job.agent), agent runs $($Job.attempts)/$MaxAttempts, failed ticks $($Job.failures)/$MaxFailures`n- error: $($Job.error)`n- unfinished steps: $left`n- state: ``.agent/state/$date.json``; the next tick resumes here$(if (Test-Blocked $Job) { ' only after a human clears attempts/failures in that file' })`n"
    [IO.File]::AppendAllText($runLog, $line, $utf8)
}
function Save-Commit([hashtable] $Job, [string] $Message, [string[]] $Own = @()) {
    # Only what changed during the job: paths already dirty when it started belong to someone else (kept as they are).
    # -Own paths go in even if they were dirty before: inbox.md is dirty whenever the user has just added a line.
    $before = @($Job.before | Where-Object { $Own -notcontains $_ })
    $paths = @(Get-Dirty | Where-Object { $_ -and ($before -notcontains $_) -and $_ -notlike '.agent/*' } | Sort-Object -Unique)
    if (!$paths) { Write-Log 'commit-empty' @{ job = $Job.id }; return }
    # A path that no longer exists (old side of a rename, a deletion) makes `git add` abort the whole call.
    $exist = @($paths | Where-Object { Test-Path -LiteralPath (Join-Path $Root $_) })
    $gone = @($paths | Where-Object { $exist -notcontains $_ })
    if ($exist) { & git @git add -A -- @exist; if ($LASTEXITCODE) { throw "git add failed ($LASTEXITCODE)" } }
    if ($gone) { & git @git rm -q --cached --ignore-unmatch -- @gone }
    # No global git identity on this machine; earlier commits carry the agent's name, e.g. Claude <claude@localhost>.
    $name = (Get-Culture).TextInfo.ToTitleCase([string] $Job.agent)
    & git @git -c "user.name=$name" -c "user.email=$($Job.agent)@localhost" commit -q -m $Message -m "Agent: $($Job.agent) (unattended, tools/heartbeat.ps1)" -- @paths
    if ($LASTEXITCODE) { throw "git commit failed ($LASTEXITCODE)" }
    $Job.commit = (& git @git rev-parse --short HEAD).Trim()
    $Job.committed = $paths
}
function Set-InboxMark([hashtable] $Job, [string] $Box, [string] $Suffix) {
    # Rewrites the job's "- [ ] task" line; "- [!]" (blocked) lines are no longer picked up, also on later days.
    $p = Join-Path $Root 'inbox.md'
    $lines = [IO.File]::ReadAllLines($p, $utf8)
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^\s*- \[ \] ' -and ($lines[$i] -replace '^\s*- \[ \] ', '').Trim() -eq $Job.task) {
            $lines[$i] = ($lines[$i] -replace '- \[ \] ', "- [$Box] ") + " -- $Suffix"
            break
        }
    }
    [IO.File]::WriteAllLines($p, $lines, $utf8)
}

# ---- run the job ----
$job = $state.jobs[$due.id]
if (!$job) {
    $job = @{ id = $due.id; kind = $due.kind; task = $due.task; attempts = 0; failures = 0; steps = [ordered]@{}; before = @(Get-Dirty); started = $local.ToString('o') }
    $state.jobs[$due.id] = $job
}
$steps = if ($due.kind -eq 'daily') { 'sample', 'write', 'ledger', 'publish', 'commit', 'notify' } else { 'run', 'mark', 'commit', 'notify' }
foreach ($s in $steps) { if (!$job.steps.Contains($s)) { $job.steps[$s] = 'todo' } }
$job.complete = $false
Save-State
Write-Log 'wake' @{ job = $job.id; kind = $job.kind }

try {
    if ($due.kind -eq 'daily') {
        $runDir = Join-Path $Root "runs/$date"
        Invoke-Step $job 'sample' {
            if (Test-Path -LiteralPath (Join-Path $runDir 'merged.json')) { return }
            # Continue from the newest earlier HN shard's window end and reuse its interest words (AGENTS daily step 3).
            # Today's folder is skipped: a half-finished sample from a failed tick must not shrink the window.
            $last = Get-ChildItem -Path (Join-Path $Root 'runs/*/discover-hn.json') -ErrorAction SilentlyContinue |
                Where-Object { $_.Directory.FullName -ne $runDir } |
                ForEach-Object { Get-Content -Raw $_.FullName | ConvertFrom-Json } | Sort-Object { [DateTimeOffset] $_.until } | Select-Object -Last 1
            $since = if ($last) { [DateTimeOffset] $last.until } else { $Now.AddDays(-1) }
            $interest = if ($last -and $last.interest) { @($last.interest) } else { @('agent', 'skill', 'claude', 'codex', 'mcp') }
            Invoke-Tool 'discover.ps1' @{ Since = $since; Until = $Now; Interest = $interest; HNStories = $true; Reddit = $true; YouTube = $true; GitHubTrending = $true; SkillsTrending = $true; Trendshift = $true; OutDir = $runDir }
            Invoke-Tool 'merge-leads.ps1' @{ Dir = $runDir }
            $job.since = Format-Utc $since; $job.until = Format-Utc $Now
        }
        Invoke-Step $job 'write' {
            $hn = Join-Path $runDir 'discover-hn.json'
            $win = if (Test-Path -LiteralPath $hn) { Get-Content -Raw $hn | ConvertFrom-Json } else { $null }
            # ConvertFrom-Json turns "...+00:00" into a local DateTime: convert back to UTC before labelling it UTC
            # (2026-11-29 09:00 run told the writer 05:04:51 "UTC" for 18:04:51Z; caught by the Codex review).
            $since = if ($job.since) { $job.since } elseif ($win) { (Format-Utc $win.since) } else { '?' }
            $until = if ($job.until) { $job.until } elseif ($win) { (Format-Utc $win.until) } else { '?' }
            $p = [IO.File]::ReadAllText((Join-Path $tools 'prompts/daily.md'), $utf8).Replace('{DATE}', $date).Replace('{SINCE}', $since).Replace('{UNTIL}', $until)
            Invoke-Woken $job $p "if (!(Select-String -LiteralPath 'reports/$date.html' -SimpleMatch 'content=`"$date`"' -Quiet)) { exit 1 }"
        }
        Invoke-Step $job 'ledger' {
            $add = Join-Path $runDir 'ledger-add.jsonl'
            if (!(Test-Path -LiteralPath $add)) { return }
            foreach ($line in [IO.File]::ReadAllLines($add, $utf8) | Where-Object { $_.Trim() }) {
                try { & (Join-Path $tools 'knowledge.ps1') -AddJson $line | Out-Null } catch { Write-Log 'ledger-skip' @{ line = $line; error = $_.Exception.Message } }
            }
        }
        Invoke-Step $job 'publish' { Invoke-Tool 'publish-report.ps1' @{ Date = $date } }
        Invoke-Step $job 'commit' { Save-Commit $job "unattended daily report $date" }
        Invoke-Step $job 'notify' {
            $desk = Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'AI 技术日报.html'
            Send-Toast "AI 技术日报 $date 已发布" $(if ($job.result) { $job.result } else { '点开查看' }) $desk
        }
    } else {
        Invoke-Step $job 'run' {
            $p = [IO.File]::ReadAllText((Join-Path $tools 'prompts/inbox.md'), $utf8).Replace('{TASK}', $job.task).Replace('{DATE}', $date)
            Invoke-Woken $job $p ''
        }
        Invoke-Step $job 'mark' { Set-InboxMark $job 'x' "$date $($job.agent): $($job.result)" }
        Invoke-Step $job 'commit' { Save-Commit $job "inbox: $($job.task)" @('inbox.md') }
        Invoke-Step $job 'notify' { Send-Toast '待办已处理' "$($job.task) -> $($job.result)" (Join-Path $Root "runs/$date.md") }
    }
    $job.complete = $true
    Save-State
    Write-Log 'done' @{ job = $job.id; agent = $job.agent; commit = $job.commit }
} catch {
    if ($_.Exception -is [System.OperationCanceledException]) {
        # Out of quota is not the job's fault: no failure counted, no breakpoint, no toast; the next tick tries again.
        Write-Log 'no-quota' @{ job = $job.id }
        exit 0
    }
    $job.failures++
    Save-State
    Write-Log 'failed' @{ job = $job.id; error = "$($_.Exception.Message)"; failures = $job.failures }
    Add-Breakpoint $job
    if (Test-Blocked $job) {
        if ($job.kind -eq 'inbox') { try { Set-InboxMark $job '!' "$date blocked: $($job.error)" } catch { } }
        Send-Toast 'AAA 需要你看一下' "$($job.id): $($job.error)" (Join-Path $Root "runs/$date.md")
    }
    exit 1
} finally {
    Remove-Item -LiteralPath $lock -ErrorAction SilentlyContinue
}
