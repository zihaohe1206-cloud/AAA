#Requires -Version 7
# Personal-agent tick: plain PowerShell decides whether anything is due and wakes an agent only then (no tokens otherwise).
#   pwsh -NoProfile -File tools/heartbeat.ps1          one tick (tools/schedule.ps1 registers it to run every 30 minutes)
#   pwsh -NoProfile -File tools/heartbeat.ps1 -Plan    print what is due and exit; wakes nothing, writes nothing
# Due work, in order, at most one job per tick:
#   1. daily  - today's report (Sydney date) when reports/<date>.html is missing and the local hour is >= -ReportHour,
#               or an unfinished daily job from an earlier tick today. Steps: sample, write, verify, ledger, publish, commit, notify.
#               Each tick first fetches the upstream branch and fast-forwards a clean tree; a report already on the
#               upstream branch (pushed by the other machine) also counts, so the two machines do not both write it.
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
    [switch] $NoNotify,
    [switch] $NoFactCheck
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
$git = @('-C', $Root, '--literal-pathspecs', '-c', 'core.quotepath=false', '-c', "core.hooksPath=$(if ($IsWindows -or $PSVersionTable.PSEdition -eq 'Desktop') { 'NUL' } else { '/dev/null' })")   # no hooks, no glob pathspecs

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
function Get-FileSha256([string] $Path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $fs = [IO.FileStream]::new($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    try { [BitConverter]::ToString($sha.ComputeHash($fs)) } finally { $fs.Dispose(); $sha.Dispose() }
}
function Get-ProtectedHash {
    # Files this script itself executes or that govern agent behavior and git outside any sandbox. A woken agent must
    # not change them: tools/ (except large model/output dirs), .agents/, .claude/skills/, .git/hooks, .git/config, and core policy docs.
    # inbox.md is guarded separately by Protect-InboxAfterAgent so user appends during a run are quarantined cleanly.
    $h = [ordered]@{}
    $files = @(foreach ($d in 'tools', '.agents', '.claude/skills', '.git/hooks') { $p = Join-Path $Root $d; if (Test-Path -LiteralPath $p) { Get-ChildItem -LiteralPath $p -Recurse -File -Force } })
    foreach ($sf in '.git/config', 'AGENTS.md', 'USER.md', 'METHOD.md', 'CATALOG.md', 'runs/last-sample.json') {
        $p = Join-Path $Root $sf
        if (Test-Path -LiteralPath $p) { $files += Get-Item -LiteralPath $p -Force }
    }
    foreach ($f in $files) {
        $fn = $f.FullName -replace '\\', '/'   # match on / so these skips also work on macOS (2026-12-01)
        if ($fn -like '*/tools/video/.venv/*' -or $fn -like '*/tools/video/.hf/*' -or $fn -like '*/tools/image/base/*' -or $fn -like '*/tools/image/out/*' -or $fn -like '*/node_modules/*') { continue }
        $h[$f.FullName.Substring($Root.Length + 1)] = Get-FileSha256 $f.FullName
    }
    $h
}
$maxCommitBytes = 5 * 1024 * 1024
function Test-CommitAllowed([hashtable] $Job, [string] $RelPath) {
    $norm = ($RelPath -replace '\\', '/') -replace '^\./', ''
    if (!$norm -or $norm -like '.agent/*') { return $false }
    if ($Job.kind -eq 'daily') {
        if ($norm -eq "reports/$date.html" -or $norm -eq "runs/$date.md" -or $norm -like "runs/$date/*" -or $norm -eq 'runs/last-sample.json' -or $norm -eq 'NEXT.md' -or $norm -eq 'ledger.jsonl') { return $true }
        foreach ($arch in @($Job.publishArchives)) {
            if ((($arch -replace '\\', '/') -replace '^\./', '') -eq $norm) { return $true }
        }
        return $false
    }
    # inbox: restrict to experiments/ (excluding *.log background outputs), today's runs/, NEXT.md, and host-marked inbox.md.
    if ($norm -like 'experiments/*' -and $norm -notlike '*.log') { return $true }
    if ($norm -eq "runs/$date.md" -or $norm -like "runs/$date/*" -or $norm -eq 'NEXT.md') { return $true }
    if ($norm -eq 'inbox.md' -and $Job.steps['mark'] -eq 'done') { return $true }
    return $false
}
function Get-DirtyState([hashtable] $Job) {
    # Pre-filter by allowlist and size before hashing so huge or locked files outside scope are never read into memory.
    $m = [ordered]@{}
    foreach ($rel in @(Get-Dirty)) {
        if (!$rel -or $rel -like '.agent/*') { continue }
        if ($Job -and !(Test-CommitAllowed $Job $rel)) { continue }
        $full = Join-Path $Root $rel
        if (!(Test-Path -LiteralPath $full -PathType Leaf)) { $m[$rel] = '<gone>'; continue }
        try {
            $fi = Get-Item -LiteralPath $full -ErrorAction Stop
            if ($fi.Length -gt $maxCommitBytes) { $m[$rel] = '<oversize>'; continue }
            $m[$rel] = Get-FileSha256 $full
        } catch {
            $m[$rel] = "<unreadable:$($_.Exception.GetType().Name)>"
        }
    }
    $m
}
function Set-JobHash([hashtable] $Job, [string] $Field, [string] $RelPath, [string] $Hash) {
    if (!$Job[$Field] -or $Job[$Field] -isnot [hashtable]) { $Job[$Field] = @{} }
    $Job[$Field][$RelPath] = $Hash
}
function Add-UniquePath([hashtable] $Job, [string] $Field, [string[]] $Paths) {
    $cur = [Collections.Generic.List[string]]::new()
    foreach ($p in @($Job[$Field])) { if ($p -and !$cur.Contains($p)) { $cur.Add($p) } }
    foreach ($p in @($Paths)) { if ($p -and !$cur.Contains($p)) { $cur.Add($p) } }
    $Job[$Field] = @($cur)
}
function Protect-InboxAfterAgent([hashtable] $Job, [string[]] $BeforeLines) {
    # Detect existing inbox.md tampering (modified/deleted pre-run lines -> fail closed), and quarantine any new "- [ ]"
    # lines added during Invoke-Woken as "- [?]" so prompt injection cannot escalate into a "user request" on the next tick.
    $p = Join-Path $Root 'inbox.md'
    if (!(Test-Path -LiteralPath $p)) {
        if ($BeforeLines.Count) { return 'deleted' }
        return 'ok'
    }
    $fs = [IO.FileStream]::new($p, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::Read)
    try {
        $reader = [IO.StreamReader]::new($fs, $utf8, $true, 4096, $true)
        $raw = $reader.ReadToEnd(); $reader.Dispose()
        $after = if ($raw.Length -eq 0) { @() } else { @($raw -split "`r?`n") }
        # Drop trailing empty element produced by final newline for line-by-line comparison.
        $trimBefore = if ($BeforeLines.Count -gt 0 -and $BeforeLines[-1] -eq '') { @($BeforeLines[0..($BeforeLines.Count - 2)]) } else { @($BeforeLines) }
        $trimAfter = if ($after.Count -gt 0 -and $after[-1] -eq '') { @($after[0..($after.Count - 2)]) } else { @($after) }
        if ($trimAfter.Count -lt $trimBefore.Count) { return 'tampered' }
        for ($i = 0; $i -lt $trimBefore.Count; $i++) {
            if ($trimAfter[$i] -cne $trimBefore[$i]) { return 'tampered' }
        }
        $quarantined = [Collections.Generic.List[string]]::new()
        for ($i = $trimBefore.Count; $i -lt $trimAfter.Count; $i++) {
            if ($trimAfter[$i] -match '^(\s*)- \[ \] (\S.*)$') {
                $quarantined.Add($Matches[2].Trim())
                $trimAfter[$i] = "$($Matches[1])- [?] $($Matches[2].Trim()) -- (added during unattended run; change [?] to [ ] to confirm)"
            }
        }
        if ($quarantined.Count) {
            $outText = ($trimAfter -join "`n") + "`n"
            $outBytes = $utf8.GetBytes($outText)
            $fs.Position = 0; $fs.SetLength(0); $fs.Write($outBytes, 0, $outBytes.Length); $fs.Flush()
            Write-Log 'inbox-quarantine' @{ job = $Job.id; items = @($quarantined) }
        }
        return 'ok'
    } finally { $fs.Dispose() }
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
function Get-RootLockName([string] $Path) {
    $resolved = $Path
    try {
        $di = [IO.DirectoryInfo]::new($Path)
        $target = $di.ResolveLinkTarget($true)
        if ($target) { $resolved = $target.FullName }
    } catch { }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { 'Local\AAA-Heartbeat-' + ([BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($resolved.TrimEnd('\', '/').ToLowerInvariant()))) -replace '-', '').Substring(0, 16) } finally { $sha.Dispose() }
}
function Set-RepoTampered([hashtable] $Job, [string[]] $Files) {
    $Job.tampered = @($Files | Sort-Object -Unique)
    $Job.failures = $MaxFailures
    Save-State
    $halt = Join-Path $agentDir 'tampered.lock'
    $doc = [ordered]@{ time = [DateTimeOffset]::UtcNow.ToString('o'); job = $Job.id; files = $Job.tampered }
    [IO.File]::WriteAllText($halt, ($doc | ConvertTo-Json -Compress), $utf8)
}
function Test-Blocked($j) {
    if ($j.failures -ge $MaxFailures) { return $true }
    if ($j.attempts -ge $MaxAttempts) {
        # Allow resuming post-agent steps (e.g. verify/publish after write already succeeded) when attempts hit cap.
        $agentStep = if ($j.kind -eq 'daily') { 'write' } else { 'run' }
        if ($j.steps -and $j.steps[$agentStep] -eq 'done') { return $false }
        return $true
    }
    return $false
}
function Resolve-Due([hashtable] $CurState) {
    $d = $null
    $daily = $CurState.jobs['daily']
    if ($daily -and !$daily.complete) {
        if (!(Test-Blocked $daily)) { $d = @{ id = 'daily'; kind = 'daily' } }
    } elseif (!$daily -and !(Test-Path -LiteralPath $reportFile) -and !$script:upstreamReport -and $local.Hour -ge $ReportHour) {
        $d = @{ id = 'daily'; kind = 'daily' }
    }
    if (!$d) {
        # Resume an unfinished unblocked inbox job (e.g. mark succeeded, commit/notify failed) before taking a new line.
        $pendingInbox = @($CurState.jobs.Values | Where-Object { $_.kind -eq 'inbox' -and !$_.complete -and !(Test-Blocked $_) } | Sort-Object started) | Select-Object -First 1
        if ($pendingInbox) {
            $d = @{ id = $pendingInbox.id; kind = 'inbox'; task = $pendingInbox.task }
        } else {
            foreach ($item in Get-InboxItems) {
                $id = Get-JobId $item
                $j = $CurState.jobs[$id]
                if ($j -and ($j.complete -or (Test-Blocked $j))) { continue }
                $d = @{ id = $id; kind = 'inbox'; task = $item }
                break
            }
        }
    }
    $d
}

# ---- two machines share origin (AGENTS "两台机器"): see what the other one pushed before deciding due work ----
# Fetch, then fast-forward only when the tree is clean; never rebase, merge with conflicts or push. When a fast-forward
# is impossible (local edits, unpushed heartbeat commits) the upstream branch is still checked for today's report, so a
# report the other machine already pushed is not written twice (2026-12-02, user asked for a pull before the due check).
function Get-Upstream {
    $u = (& git @git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null | Out-String).Trim()
    if ($LASTEXITCODE -or !$u) { return $null }
    $u
}
function Sync-Upstream {
    $u = Get-Upstream
    if (!$u) { return 'no-upstream' }
    $env:GIT_TERMINAL_PROMPT = '0'; $env:GCM_INTERACTIVE = 'never'   # never wait on a login prompt nobody answers
    # Keep the first stderr line: 6 of 52 ticks on 2026-12-01..04 logged a bare fetch-failed with no reason.
    $fetchOut = @(& git @git fetch --quiet $u.Split('/')[0] 2>&1)   # no Select -First here: it stops git early and LASTEXITCODE stays 0
    $fetchCode = $LASTEXITCODE
    $fetchErr = $fetchOut | ForEach-Object { "$_" } | Where-Object { $_.Trim() } | Select-Object -First 1
    if ($fetchCode) {
        $script:fetchError = if ($fetchErr) { ($fetchErr -replace '://[^/@\s]+@', '://***@').Trim() } else { "git fetch exited $fetchCode" }
        if ($script:fetchError.Length -gt 200) { $script:fetchError = $script:fetchError.Substring(0, 200) }
        return 'fetch-failed'
    }
    $behind = (& git @git rev-list --count "HEAD..$u" 2>$null | Out-String).Trim()
    if ($LASTEXITCODE -or $behind -eq '0') { return 'up-to-date' }
    if (@(Get-Dirty).Count) { return 'dirty' }
    & git @git merge --ff-only --quiet $u 2>$null
    if ($LASTEXITCODE) { return 'not-ff' }
    'pulled'
}
function Test-UpstreamReport {
    $u = Get-Upstream
    if (!$u) { return $false }
    & git @git cat-file -e "${u}:reports/$date.html" 2>$null
    $LASTEXITCODE -eq 0
}

$reportFile = Join-Path $Root "reports/$date.html"
$script:upstreamReport = $false
if ($Plan) {
    $script:upstreamReport = Test-UpstreamReport   # no fetch: -Plan writes nothing, it only reads the last fetched refs
    $state = Read-State
    $due = Resolve-Due $state
    [pscustomobject]@{ date = $date; localTime = $local.ToString('HH:mm'); due = $(if ($due) { $due.kind } else { 'nothing' }); id = $due.id; task = $due.task }
    return
}
New-Item -ItemType Directory -Force (Join-Path $agentDir 'state') | Out-Null

# ---- lock before reading state or deciding due work (eliminates TOCTOU and stale-state double dispatch) ----
$mutex = [Threading.Mutex]::new($false, (Get-RootLockName $Root))
$locked = $false
try {
    try { $locked = $mutex.WaitOne(0) }
    catch [Threading.AbandonedMutexException] { $locked = $true }
    if (!$locked) { Write-Log 'locked'; return }
    $tamperHalt = Join-Path $agentDir 'tampered.lock'
    if (Test-Path -LiteralPath $tamperHalt -PathType Leaf) {
        Write-Log 'tampered-halt' @{ file = $tamperHalt }
        return
    }
    $sync = Sync-Upstream
    if ($sync -eq 'fetch-failed') { Write-Log 'sync' @{ result = $sync; error = $script:fetchError } }
    elseif ($sync -notin 'up-to-date', 'no-upstream') { Write-Log 'sync' @{ result = $sync } }
    $script:upstreamReport = Test-UpstreamReport
    # Zero-token quota reset watcher -> macOS Calendar + toast (only on real unattended ticks, never on pinned-clock tests)
    if (!$NoNotify -and !$nowPinned) {
        $qrScript = Join-Path $tools 'check-quota-reset.ps1'
        if (Test-Path -LiteralPath $qrScript) {
            try { & pwsh -NoProfile -File $qrScript -Root $Root | Out-Null; if ($LASTEXITCODE) { Write-Log 'quota-reset-error' @{ exit = $LASTEXITCODE } } }
            catch { Write-Log 'quota-reset-error' @{ error = $_.Exception.Message } }
        }
    }
    $state = Read-State
    $due = Resolve-Due $state
    if (!$due) { Write-Log 'idle'; return }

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
function Select-Agent([string] $Exclude = '') {
    if ($Agent -and !$Exclude) { return $Agent }
    $quotaFile = Join-Path $tools 'quota.ps1'
    if (Test-Path -LiteralPath $quotaFile -PathType Leaf) {
        try {
            $rows = @(& pwsh -NoProfile -File $quotaFile -Json | ConvertFrom-Json)
            $usable = @($rows | Where-Object usable | Sort-Object { [int] $_.'5h' } -Descending)
            if ($Exclude) {
                $other = @($usable | Where-Object { $_.agent -ne $Exclude } | Select-Object -First 1)
                if ($other) { return $other[0].agent }
            }
            $best = $usable | Select-Object -First 1
            if ($best) { return $best.agent }
        } catch { }
    }
    if ($Agent) { return $Agent }
    return $null
}
function Invoke-Woken([hashtable] $Job, [string] $TaskPrompt, [string] $Check) {
    # Exit 4 is the agent CLI itself failing (2026-12-06: agy "User location is not supported" while its /usage still
    # reads fine, so quota.ps1 keeps ranking it first). Retry with another usable agent instead of the same one.
    $who = if ([string] $Job.error -match 'dispatch exit 4 \((\w+)\)') { Select-Agent -Exclude $Matches[1] } else { Select-Agent }
    if (!$who) { throw [System.OperationCanceledException]::new('no agent has usable quota (tools/quota.ps1)') }
    $Job.agent = $who
    $Job.attempts++
    Save-State
    $runDir = Join-Path $agentDir "runs/$date-$($Job.id)-$($Job.attempts)"
    New-Item -ItemType Directory -Force $runDir | Out-Null
    $promptFile = Join-Path $runDir 'prompt.md'
    $text = [IO.File]::ReadAllText((Join-Path $tools 'prompts/unattended.md'), $utf8) + "`n`n" + $TaskPrompt
    [IO.File]::WriteAllText($promptFile, $text, $utf8)
    $dispatchLog = Join-Path $runDir 'dispatch.jsonl'
    $a = @('-NoProfile', '-File', (Join-Path $tools 'dispatch.ps1'), '-Agent', $who, '-Kind', 'design', '-PromptFile', $promptFile,
        '-Dir', $Root, '-Log', $dispatchLog, '-Web', '-Unattended',
        '-ClaudeTools', 'Read,Write,Edit,Glob,Grep,WebFetch,WebSearch', '-MaxEffort', 'high')
    if ($Check) { $a += @('-Check', $Check) }
    $guardBefore = Get-ProtectedHash
    $inboxFile = Join-Path $Root 'inbox.md'
    $inboxBeforeLines = if (Test-Path -LiteralPath $inboxFile) { @([IO.File]::ReadAllLines($inboxFile, $utf8)) } else { @() }
    $dirtyBeforeAgent = Get-DirtyState $Job
    & pwsh @a | Out-Null
    $code = $LASTEXITCODE
    $guardAfter = Get-ProtectedHash
    $touched = @(@($guardBefore.Keys) + @($guardAfter.Keys) | Sort-Object -Unique | Where-Object { $guardBefore[$_] -ne $guardAfter[$_] })
    $inboxGuard = Protect-InboxAfterAgent $Job $inboxBeforeLines
    if ($inboxGuard -ne 'ok') { $touched += 'inbox.md' }
    if ($touched) {
        # Stop before this script runs anything the agent may have rewritten; halt repo until human clears tampered.lock.
        Set-RepoTampered $Job $touched
        throw "agent changed protected files, job stopped for a human: $($Job.tampered -join ', ')"
    }
    if ($code -eq 2) {
        # P1-9: exit 2 before attempt 1 ever ran an agent is a pure quota deferral, not a job failure; roll back attempts.
        $ranAgent = $false
        if (Test-Path -LiteralPath $dispatchLog) {
            $dRows = @([IO.File]::ReadAllLines($dispatchLog, $utf8) | Where-Object { $_.Trim() } | ForEach-Object { try { $_ | ConvertFrom-Json } catch { $null } } | Where-Object { $_ })
            if (@($dRows | Where-Object { $_.status -ne 'quota-stop' -or $_.attempt -gt 1 }).Count -gt 0) { $ranAgent = $true }
        }
        if (!$ranAgent) {
            $Job.attempts = [math]::Max(0, $Job.attempts - 1)
            Save-State
            throw [System.OperationCanceledException]::new("dispatch quota-stop before agent run ($who); log $runDir")
        }
    }
    $dirtyAfterAgent = Get-DirtyState $Job
    $agentDelta = @($dirtyAfterAgent.Keys | Where-Object { !$dirtyBeforeAgent.Contains($_) -or $dirtyBeforeAgent[$_] -ne $dirtyAfterAgent[$_] })
    Add-UniquePath $Job 'touched' $agentDelta
    foreach ($rel in $agentDelta) { Set-JobHash $Job 'touchedHashes' $rel $dirtyAfterAgent[$rel] }
    $logs = @(Get-ChildItem -LiteralPath $runDir -Filter 'agent-*.log' | Sort-Object LastWriteTime)
    $result = ''
    if ($logs) {
        # claude/agy print JSON (final text in .result/.response); codex prints plain text that echoes the prompt first,
        # so template lines with <placeholders> are skipped and the last real single-line RESULT wins.
        $raw = [IO.File]::ReadAllText($logs[-1].FullName, $utf8)
        $text = $raw
        try { $j = $raw | ConvertFrom-Json -ErrorAction Stop; foreach ($k in 'result', 'response', 'text') { if ($j.$k -is [string]) { $text = $j.$k; break } } } catch { }
        $m = @([regex]::Matches($text, '(?m)^[ \t]*RESULT:[ \t]*([^\r\n]+)') | ForEach-Object { ($_.Groups[1].Value -replace '[\r\n]+', ' ').Trim() } | Where-Object { $_ -and $_ -notmatch '<[^>]+>' })
        if ($m) { $result = $m[-1] }
    }
    $Job.result = $result
    Save-State
    if ($code -ne 0) { throw "dispatch exit $code ($who); log $runDir" }
    if ([string]::IsNullOrWhiteSpace($result)) { throw "agent produced no RESULT line ($who); log $runDir" }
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
    } catch [System.OperationCanceledException] {
        # Quota deferral is not a step failure; leave the step in its prior state so the next tick retries cleanly.
        throw
    } catch {
        $Job.steps[$Name] = 'failed'
        $Job.error = "${Name}: $($_.Exception.Message)"
        Save-State
        throw
    }
}
function Get-LastSampleCheckpoint([string] $TodayRunDir) {
    # Merge runs/last-sample.json and historical complete runs/**/discover-hn.json outside today's folder tree.
    # Folders whose sibling sample-summary.json marks complete=false are skipped so partial failures are never bypassed next day.
    $cands = [Collections.Generic.List[object]]::new()
    $cpFile = Join-Path $Root 'runs/last-sample.json'
    if (Test-Path -LiteralPath $cpFile -PathType Leaf) {
        try { $c = Get-Content -Raw -LiteralPath $cpFile | ConvertFrom-Json; if ($c.until) { $cands.Add($c) } } catch { }
    }
    $runsRoot = Join-Path $Root 'runs'
    $todayPrefix = $TodayRunDir.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    if (Test-Path -LiteralPath $runsRoot -PathType Container) {
        foreach ($f in @(Get-ChildItem -LiteralPath $runsRoot -Filter 'discover-hn.json' -Recurse -File -ErrorAction SilentlyContinue)) {
            if ($f.Directory.FullName -eq $TodayRunDir -or $f.FullName.StartsWith($todayPrefix, [StringComparison]::OrdinalIgnoreCase)) { continue }
            $sibSummary = Join-Path $f.Directory.FullName 'sample-summary.json'
            if (Test-Path -LiteralPath $sibSummary -PathType Leaf) {
                try {
                    $s = Get-Content -Raw -LiteralPath $sibSummary | ConvertFrom-Json
                    if ($s.complete -ne $true) { continue }
                } catch { continue }
            }
            try { $c = Get-Content -Raw -LiteralPath $f.FullName | ConvertFrom-Json; if ($c.until) { $cands.Add($c) } } catch { }
        }
    }
    if (!$cands.Count) { return $null }
    @($cands | Sort-Object { [DateTimeOffset] $_.until })[-1]
}
function Get-NormalizedUrl([string] $Url) {
    # Preserve exact repo subpaths/tags (e.g. /releases/tag/v1 vs v2) while dropping tracking query params and trailing slash.
    $u = [uri] $Url
    $hostName = ($u.Host -replace '^www\.').ToLowerInvariant()
    $path = $u.AbsolutePath.TrimEnd('/')
    $query = @($u.Query.TrimStart('?') -split '&' | Where-Object { $_ -and $_ -notmatch '^(utm_[a-z]+|ref|ref_src|share|spm|fbclid|gclid|si)=' } | Sort-Object) -join '&'
    $hostName + $path + $(if ($query) { "?$query" })
}
function Test-DailyReportLinks([string] $HtmlPath, [string] $LedgerAddPath) {
    $leadKeyScript = Join-Path $tools 'lead-key.ps1'
    if (!(Test-Path -LiteralPath $leadKeyScript -PathType Leaf)) { throw 'required tools/lead-key.ps1 missing for daily link verification' }
    . $leadKeyScript
    $allowedUrls = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $allowedKeys = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($srcFile in (Join-Path $Root 'ledger.jsonl'), $LedgerAddPath) {
        if (!(Test-Path -LiteralPath $srcFile -PathType Leaf)) { continue }
        foreach ($line in [IO.File]::ReadAllLines($srcFile, $utf8) | Where-Object { $_.Trim() }) {
            try {
                $r = $line | ConvertFrom-Json -ErrorAction Stop
                if ($r.key) { [void] $allowedKeys.Add([string] $r.key) }
                if ($r.url) {
                    $uStr = [string] $r.url
                    try { [void] $allowedUrls.Add((Get-NormalizedUrl $uStr)) } catch { }
                    try { [void] $allowedKeys.Add((Get-LeadKey $uStr)) } catch { }
                }
            } catch { }
        }
    }
    $rawHtml = [IO.File]::ReadAllText($HtmlPath, $utf8)
    # Strip HTML comments so links inside comments are not checked, and reject forged VERDICT lines in report HTML.
    $html = [regex]::Replace($rawHtml, '(?s)<!--.*?-->', '')
    if ($html -match '(?m)^\s*VERDICT\s*:') { throw 'report HTML contains forbidden VERDICT: marker' }
    $unlogged = [Collections.Generic.List[string]]::new()
    foreach ($m in [regex]::Matches($html, '(?is)<a\b[^>]*\bhref\s*=\s*(?:"([^"]*)"|''([^'']*)''|([^\s"''=<>`]+))')) {
        $rawHref = if ($m.Groups[1].Success) { $m.Groups[1].Value } elseif ($m.Groups[2].Success) { $m.Groups[2].Value } else { $m.Groups[3].Value }
        $href = [Net.WebUtility]::HtmlDecode($rawHref).Trim()
        if ($href -notmatch '^https?://') { continue }
        $normUrl = try { Get-NormalizedUrl $href } catch { $href }
        if ($allowedUrls.Contains($normUrl)) { continue }
        # Fall back to canonical lead-key only for canonical paper/video/reddit or GitHub repo-root URLs (not arbitrary subpaths).
        $uObj = try { [uri] $href } catch { $null }
        $isGithubSubpath = $uObj -and (($uObj.Host -replace '^www\.').ToLowerInvariant() -eq 'github.com') -and ($uObj.AbsolutePath.Trim('/') -split '/').Count -gt 2
        $k = try { Get-LeadKey $href } catch { $href }
        if (!$isGithubSubpath -and $allowedKeys.Contains($k)) { continue }
        if (!$unlogged.Contains($href)) { $unlogged.Add($href) }
    }
    if ($unlogged.Count) { throw "report cites URL(s) missing from ledger-add.jsonl/ledger.jsonl: $($unlogged -join ', ')" }
}
function Read-AgentResponseText([string] $Raw) {
    if ([string]::IsNullOrWhiteSpace($Raw)) { return '' }
    try {
        $j = $Raw.Trim() | ConvertFrom-Json -ErrorAction Stop
        foreach ($k in 'result', 'response', 'text') { if ($j.$k -is [string]) { return $j.$k } }
    } catch { }
    # Fallback when diagnostic lines precede a JSON reply: scan balanced {...} blocks from the end.
    $len = $Raw.Length
    $lastText = $null
    $i = 0
    while ($i -lt $len) {
        if ($Raw[$i] -ne '{') { $i++; continue }
        $start = $i; $depth = 0; $inStr = $false; $esc = $false; $end = -1
        for ($j = $i; $j -lt $len; $j++) {
            $ch = $Raw[$j]
            if ($inStr) { if ($esc) { $esc = $false } elseif ($ch -eq '\') { $esc = $true } elseif ($ch -eq '"') { $inStr = $false } }
            else { if ($ch -eq '"') { $inStr = $true } elseif ($ch -eq '{') { $depth++ } elseif ($ch -eq '}') { $depth--; if ($depth -eq 0) { $end = $j; break } } }
        }
        if ($end -lt 0) { break }
        try {
            $obj = $Raw.Substring($start, $end - $start + 1) | ConvertFrom-Json -ErrorAction Stop
            foreach ($k in 'result', 'response', 'text') { if ($obj.$k -is [string]) { $lastText = $obj.$k; break } }
            $i = $end + 1; continue
        } catch { }
        $i++
    }
    if ($null -ne $lastText) { return $lastText }
    return $Raw
}
function Invoke-DailyFactCheck([hashtable] $Job) {
    if ($NoFactCheck) { return }
    $verifyPrompt = Join-Path $tools 'prompts/verify-daily.md'
    if (!(Test-Path -LiteralPath $verifyPrompt -PathType Leaf)) { throw 'required tools/prompts/verify-daily.md missing for daily fact-check' }
    $judge = Select-Agent -Exclude ([string] $Job.agent)
    if (!$judge) { throw [System.OperationCanceledException]::new('no agent has usable quota for daily fact-check') }
    $vDir = Join-Path $agentDir "runs/$date-daily-verify-$($Job.attempts)"
    New-Item -ItemType Directory -Force $vDir | Out-Null
    $pFile = Join-Path $vDir 'prompt.md'
    $text = [IO.File]::ReadAllText((Join-Path $tools 'prompts/unattended.md'), $utf8) + "`n`n" +
        [IO.File]::ReadAllText($verifyPrompt, $utf8).Replace('{DATE}', $date)
    [IO.File]::WriteAllText($pFile, $text, $utf8)
    $dLog = Join-Path $vDir 'dispatch.jsonl'
    $a = @('-NoProfile', '-File', (Join-Path $tools 'dispatch.ps1'), '-Agent', $judge, '-Kind', 'judge', '-PromptFile', $pFile,
        '-Dir', $Root, '-Log', $dLog, '-Web', '-Unattended',
        '-ClaudeTools', 'Read,Glob,Grep,WebFetch,WebSearch', '-MaxEffort', 'low')
    $guardBefore = Get-ProtectedHash
    $inboxFile = Join-Path $Root 'inbox.md'
    $inboxBeforeLines = if (Test-Path -LiteralPath $inboxFile) { @([IO.File]::ReadAllLines($inboxFile, $utf8)) } else { @() }
    $ledgerAddPath = Join-Path $Root "runs/$date/ledger-add.jsonl"
    $repBefore = Get-FileSha256 $reportFile
    $addBefore = if (Test-Path -LiteralPath $ledgerAddPath -PathType Leaf) { Get-FileSha256 $ledgerAddPath } else { '<none>' }
    & pwsh @a | Out-Null
    $code = $LASTEXITCODE
    $guardAfter = Get-ProtectedHash
    $touched = @(@($guardBefore.Keys) + @($guardAfter.Keys) | Sort-Object -Unique | Where-Object { $guardBefore[$_] -ne $guardAfter[$_] })
    $inboxGuard = Protect-InboxAfterAgent $Job $inboxBeforeLines
    if ($inboxGuard -ne 'ok') { $touched += 'inbox.md' }
    $repAfter = if (Test-Path -LiteralPath $reportFile -PathType Leaf) { Get-FileSha256 $reportFile } else { '<gone>' }
    $addAfter = if (Test-Path -LiteralPath $ledgerAddPath -PathType Leaf) { Get-FileSha256 $ledgerAddPath } else { '<none>' }
    if ($repAfter -ne $repBefore) { $touched += "reports/$date.html" }
    if ($addAfter -ne $addBefore) { $touched += "runs/$date/ledger-add.jsonl" }
    if ($touched) {
        Set-RepoTampered $Job $touched
        throw "verifier modified protected or read-only files: $($Job.tampered -join ', ')"
    }
    if ($code -eq 2) { throw [System.OperationCanceledException]::new("fact-check quota-stop ($judge)") }
    if ($code -ne 0) { throw "fact-check dispatch exit $code ($judge); log $vDir" }
    $logs = @(Get-ChildItem -LiteralPath $vDir -Filter 'agent-*.log' | Sort-Object LastWriteTime)
    $verdict = ''
    if ($logs) {
        $raw = [IO.File]::ReadAllText($logs[-1].FullName, $utf8)
        $outText = Read-AgentResponseText $raw
        $m = @([regex]::Matches($outText, '(?m)^[ \t]*VERDICT:[ \t]*((?:PASS|FAIL)(?:\s+[^\r\n]*)?)[ \t]*$') | ForEach-Object { $_.Groups[1].Value.Trim() } | Where-Object { $_ -and $_ -notmatch '<[^>]+>' })
        if ($m) { $verdict = $m[-1] }
    }
    $Job.verifyAgent = $judge
    $Job.verifyVerdict = $verdict
    Save-State
    if ($verdict -notmatch '^PASS(?:\s|$)') { throw "fact-check did not pass ($judge): $(if ($verdict) { $verdict } else { 'missing VERDICT line' })" }
}
function Add-Breakpoint([hashtable] $Job) {
    $runLog = Join-Path $Root "runs/$date.md"
    $left = @($Job.steps.Keys | Where-Object { $Job.steps[$_] -ne 'done' }) -join ', '
    $line = "`n## heartbeat breakpoint ($($local.ToString('HH:mm')) Sydney)`n`n- job ``$($Job.id)`` ($($Job.kind)), agent $($Job.agent), agent runs $($Job.attempts)/$MaxAttempts, failed ticks $($Job.failures)/$MaxFailures`n- error: $($Job.error)`n- unfinished steps: $left`n- state: ``.agent/state/$date.json``; the next tick resumes here$(if (Test-Blocked $Job) { ' only after a human clears attempts/failures in that file' })`n"
    [IO.File]::AppendAllText($runLog, $line, $utf8)
    $rel = "runs/$date.md"
    Add-UniquePath $Job 'hostTouched' @($rel)
    Set-JobHash $Job 'hostHashes' $rel (Get-FileSha256 $runLog)
}
function Save-Commit([hashtable] $Job, [string] $Message, [string[]] $Own = @()) {
    # Only commit paths touched by this job's agent/host steps, inside the job kind's allowlist, not already dirty
    # before the job (except -Own), <= 5 MB, and still matching the SHA-256 captured when the step finished.
    if ($Job.kind -eq 'daily') {
        if (!$Job.publishedReportHash) { throw "missing published report hash for reports/$date.html" }
        if (!(Test-Path -LiteralPath $reportFile) -or (Get-FileSha256 $reportFile) -ne $Job.publishedReportHash) {
            throw "published report changed before commit: reports/$date.html"
        }
    }
    $dirtyNow = @(Get-Dirty)
    $before = @($Job.before | Where-Object { $Own -notcontains $_ })
    $candidates = @(@($Job.touched) + @($Job.hostTouched) + @($Own) | Where-Object { $_ -and ($dirtyNow -contains $_) } | Sort-Object -Unique)
    $hostHashes = if ($Job.hostHashes -is [hashtable]) { $Job.hostHashes } else { @{} }
    $touchedHashes = if ($Job.touchedHashes -is [hashtable]) { $Job.touchedHashes } else { @{} }
    $paths = [Collections.Generic.List[string]]::new()
    $skipped = [Collections.Generic.List[string]]::new()
    foreach ($rel in $candidates) {
        if ($before -contains $rel) { $skipped.Add("$rel (pre-existing dirty)"); continue }
        if (!(Test-CommitAllowed $Job $rel)) { $skipped.Add($rel); continue }
        $full = Join-Path $Root $rel
        $exists = Test-Path -LiteralPath $full -PathType Leaf
        if ($exists -and (Get-Item -LiteralPath $full).Length -gt $maxCommitBytes) {
            if ($Job.kind -eq 'daily' -and $rel -eq "reports/$date.html") { throw "required daily report exceeds 5 MB limit: $rel" }
            $skipped.Add("$rel (>5MB)")
            continue
        }
        $expectedHash = if ($hostHashes.ContainsKey($rel)) { $hostHashes[$rel] } elseif ($touchedHashes.ContainsKey($rel)) { $touchedHashes[$rel] } else { $null }
        if ($expectedHash) {
            $curHash = if ($exists) { try { Get-FileSha256 $full } catch { '<unreadable>' } } else { '<gone>' }
            if ($curHash -ne $expectedHash) {
                $skipped.Add("$rel (changed since step)")
                continue
            }
        }
        $paths.Add($rel)
    }
    foreach ($d in $dirtyNow) {
        if ($d -and ($before -notcontains $d) -and ($candidates -notcontains $d) -and $d -notlike '.agent/*' -and !$skipped.Contains($d)) {
            $skipped.Add($d)
        }
    }
    if ($skipped.Count) { Write-Log 'commit-skipped' @{ job = $Job.id; skipped = @($skipped) } }
    if (!$paths.Count) { Write-Log 'commit-empty' @{ job = $Job.id }; return }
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
    $Job.committed = @($paths)
}
function Set-InboxMark([hashtable] $Job, [string] $Box, [string] $Suffix) {
    # Rewrites the job's "- [ ] task" line inside a single non-shared-write handle so concurrent editors cannot be
    # silently overwritten; sanitizes Suffix to a single line and throws when the target line is missing or ambiguous.
    $p = Join-Path $Root 'inbox.md'
    if (!(Test-Path -LiteralPath $p)) { throw 'inbox.md missing' }
    $safeSuffix = ($Suffix -replace '[\r\n]+', ' ').Trim()
    $fs = [IO.FileStream]::new($p, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::Read)
    try {
        $reader = [IO.StreamReader]::new($fs, $utf8, $true, 4096, $true)
        $raw = $reader.ReadToEnd(); $reader.Dispose()
        $lines = if ($raw.Length -eq 0) { @() } else { @($raw -split "`r?`n") }
        $hadTrailingNl = $raw.EndsWith("`n")
        if ($hadTrailingNl -and $lines.Count -gt 0 -and $lines[-1] -eq '') { $lines = @($lines[0..($lines.Count - 2)]) }
        $hits = [Collections.Generic.List[int]]::new()
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match '^\s*- \[ \] ' -and ($lines[$i] -replace '^\s*- \[ \] ', '').Trim() -eq $Job.task) {
                $hits.Add($i)
            }
        }
        if ($hits.Count -eq 0) { throw "inbox line not found: $($Job.task)" }
        if ($hits.Count -gt 1) { throw "multiple matching inbox lines found: $($Job.task)" }
        $idx = $hits[0]
        $lines[$idx] = ($lines[$idx] -replace '^(\s*)- \[ \] ', "`$1- [$Box] ") + " -- $safeSuffix"
        $outText = ($lines -join "`n") + "`n"
        $outBytes = $utf8.GetBytes($outText)
        $fs.Position = 0; $fs.SetLength(0); $fs.Write($outBytes, 0, $outBytes.Length); $fs.Flush()
    } finally { $fs.Dispose() }
    Add-UniquePath $Job 'hostTouched' @('inbox.md')
    Set-JobHash $Job 'hostHashes' 'inbox.md' (Get-FileSha256 $p)
}

# ---- run the job ----
$job = $state.jobs[$due.id]
if (!$job) {
    $job = @{ id = $due.id; kind = $due.kind; task = $due.task; attempts = 0; failures = 0; steps = [ordered]@{}; before = @(Get-Dirty); started = $local.ToString('o') }
    $state.jobs[$due.id] = $job
}
$steps = if ($due.kind -eq 'daily') { 'sample', 'write', 'verify', 'ledger', 'publish', 'commit', 'notify' } else { 'run', 'mark', 'commit', 'notify' }
foreach ($s in $steps) { if (!$job.steps.Contains($s)) { $job.steps[$s] = 'todo' } }
$job.complete = $false
Save-State
Write-Log 'wake' @{ job = $job.id; kind = $job.kind }

try {
    if ($due.kind -eq 'daily') {
        $runDir = Join-Path $Root "runs/$date"
        Invoke-Step $job 'sample' {
            $summaryPath = Join-Path $runDir 'sample-summary.json'
            $ranSample = $false
            if (!(Test-Path -LiteralPath (Join-Path $runDir 'merged.json'))) {
                $beforeSample = @(Get-Dirty)
                # P1-11: shared checkpoint from runs/last-sample.json + recursive complete runs/**/discover-hn.json (excluding today).
                $last = Get-LastSampleCheckpoint $runDir
                $since = if ($last) { [DateTimeOffset] $last.until } else { $Now.AddDays(-1) }
                # Cap lookback at 5 days so prolonged partial failures never exceed YouTube's 7-day filter limit and permanently freeze checkpoints.
                if (($Now - $since).TotalDays -gt 5) { $since = $Now.AddDays(-5) }
                $interest = if ($last -and $last.interest) { @($last.interest) } else { @('agent', 'skill', 'claude', 'codex', 'mcp') }
                Remove-Item -LiteralPath (Join-Path $runDir 'triaged.json') -Force -ErrorAction SilentlyContinue
                Invoke-Tool 'discover.ps1' @{ Since = $since; Until = $Now; Interest = $interest; HNStories = $true; HNBroad = $true; Lobsters = $true; Feeds = $true; V2EXWide = $true; RedditWide = $true; YouTube = $true; GitHubTrending = $true; SkillsTrending = $true; Trendshift = $true; OutDir = $runDir }
                Invoke-Tool 'merge-leads.ps1' @{ Dir = $runDir }
                if (Test-Path -LiteralPath (Join-Path $Root 'tools/triage-leads.ps1') -PathType Leaf) {
                    $triageArgs = @{ Dir = $runDir; TimeoutSec = 120 }
                    if ($Agent) { $triageArgs.Agent = $Agent }
                    try { Invoke-Tool 'triage-leads.ps1' $triageArgs }
                    catch { Write-Warning "triage-leads.ps1 failed, daily will fall back to merged.json: $($_.Exception.Message)" }
                }
                $job.since = Format-Utc $since; $job.until = Format-Utc $Now
                $ranSample = $true
                $sampleFiles = @(Get-Dirty | Where-Object { ($beforeSample -notcontains $_) -and (($_ -replace '\\', '/') -like "runs/$date/*") })
                Add-UniquePath $job 'hostTouched' $sampleFiles
                foreach ($sf in $sampleFiles) { $full = Join-Path $Root $sf; if (Test-Path -LiteralPath $full -PathType Leaf) { Set-JobHash $job 'hostHashes' $sf (Get-FileSha256 $full) } }
            }
            $job.sampleIncomplete = @()
            if (Test-Path -LiteralPath $summaryPath -PathType Leaf) {
                $sum = Get-Content -Raw -LiteralPath $summaryPath | ConvertFrom-Json
                if ($sum.complete -eq $true) {
                    if ($ranSample) {
                        $cpFile = Join-Path $Root 'runs/last-sample.json'
                        $cpDoc = [ordered]@{ since = $sum.since; until = $sum.until; interest = @($sum.interest); updatedUtc = [DateTimeOffset]::UtcNow.ToString('o') }
                        [IO.File]::WriteAllText("$cpFile.partial", (ConvertTo-Json -InputObject $cpDoc -Depth 5), $utf8)
                        Move-Item -LiteralPath "$cpFile.partial" -Destination $cpFile -Force
                        Add-UniquePath $job 'hostTouched' @('runs/last-sample.json')
                        Set-JobHash $job 'hostHashes' 'runs/last-sample.json' (Get-FileSha256 $cpFile)
                    }
                } else {
                    $job.sampleIncomplete = @(@($sum.failed) + @($sum.partial) | Where-Object { $_ })
                }
            }
        }
        Invoke-Step $job 'write' {
            $hn = Join-Path $runDir 'discover-hn.json'
            $win = if (Test-Path -LiteralPath $hn) { Get-Content -Raw $hn | ConvertFrom-Json } else { $null }
            # ConvertFrom-Json turns "...+00:00" into a local DateTime: convert back to UTC before labelling it UTC
            # (2026-11-29 09:00 run told the writer 05:04:51 "UTC" for 18:04:51Z; caught by the Codex review).
            $since = if ($job.since) { $job.since } elseif ($win) { (Format-Utc $win.since) } else { '?' }
            $until = if ($job.until) { $job.until } elseif ($win) { (Format-Utc $win.until) } else { '?' }
            $p = [IO.File]::ReadAllText((Join-Path $tools 'prompts/daily.md'), $utf8).Replace('{DATE}', $date).Replace('{SINCE}', $since).Replace('{UNTIL}', $until)
            $inc = @($job.sampleIncomplete | Where-Object { $_ })
            if ($inc.Count -gt 0) {
                $p += "`n`n注意：本轮以下来源采集未完整成功（$($inc -join '、')），请在日报页脚注明未能核实这些来源，且不要把 NEXT.md 的采样截止前移到本轮时间。"
            }
            if ($job.verifyFeedback) {
                $p += "`n`n上一版草稿未通过发布前校验（$($job.verifyFeedback)），请修正 reports/$date.html 与 runs/$date/ledger-add.jsonl 后重新交付。"
            }
            # Avoid naming reports/$date.html as a bare path token so dispatch Get-CheckGuard does not freeze a failed draft across retries.
            Invoke-Woken $job $p "if (!(Select-String -LiteralPath (Join-Path 'reports' ('$date' + '.html')) -SimpleMatch 'content=`"$date`"' -Quiet)) { exit 1 }"
            $job.verifyFeedback = $null
        }
        Invoke-Step $job 'verify' {
            if (!(Test-Path -LiteralPath $reportFile -PathType Leaf)) { throw "report missing before verify: reports/$date.html" }
            $ledgerAddPath = Join-Path $runDir 'ledger-add.jsonl'
            try {
                Test-DailyReportLinks $reportFile $ledgerAddPath
                $checkDocs = Join-Path $tools 'check-docs.ps1'
                if (!(Test-Path -LiteralPath $checkDocs -PathType Leaf)) { throw 'required tools/check-docs.ps1 missing for daily verification' }
                $global:LASTEXITCODE = 0
                $cdOut = & $checkDocs -Root $Root 2>&1 | Out-String
                if ($LASTEXITCODE -ne 0) { throw "check-docs.ps1 failed: $($cdOut.Trim())" }
                Invoke-DailyFactCheck $job
            } catch [System.OperationCanceledException] {
                throw
            } catch {
                # Reset write to todo so the next tick actually revises the draft instead of re-rolling the judge on an unchanged file.
                if (!$job.tampered) {
                    $job.steps['write'] = 'todo'
                    $job.verifyFeedback = $_.Exception.Message
                    Save-State
                }
                throw
            }
            $job.verifiedReportHash = Get-FileSha256 $reportFile
            $job.verifiedLedgerAddHash = if (Test-Path -LiteralPath $ledgerAddPath -PathType Leaf) { Get-FileSha256 $ledgerAddPath } else { '<none>' }
        }
        Invoke-Step $job 'ledger' {
            # P1-12: verify draft/ledger-add still match verified hashes; validate all lines in a disposable copy with pinned date; import idempotently.
            $add = Join-Path $runDir 'ledger-add.jsonl'
            $curAddHash = if (Test-Path -LiteralPath $add -PathType Leaf) { Get-FileSha256 $add } else { '<none>' }
            if ($job.verifiedLedgerAddHash -and $curAddHash -ne $job.verifiedLedgerAddHash) {
                $job.steps['verify'] = 'todo'; Save-State
                throw "ledger-add.jsonl changed after verify; re-verification required"
            }
            if (!(Test-Path -LiteralPath $add)) { return }
            $rawLines = [IO.File]::ReadAllLines($add, $utf8)
            $entries = [Collections.Generic.List[object]]::new()
            for ($li = 0; $li -lt $rawLines.Count; $li++) {
                if ($rawLines[$li].Trim()) { $entries.Add([pscustomobject]@{ Num = ($li + 1); Text = $rawLines[$li] }) }
            }
            if (!$entries.Count) { return }
            $pinnedToday = [datetime]::ParseExact($date, 'yyyy-MM-dd', [cultureinfo]::InvariantCulture)
            $tmpLedger = Join-Path ([IO.Path]::GetTempPath()) ('hb-ledger-' + [guid]::NewGuid().ToString('N'))
            New-Item -ItemType Directory -Force $tmpLedger | Out-Null
            try {
                $realLedger = Join-Path $Root 'ledger.jsonl'
                if (Test-Path -LiteralPath $realLedger -PathType Leaf) { Copy-Item -LiteralPath $realLedger (Join-Path $tmpLedger 'ledger.jsonl') }
                $bad = [Collections.Generic.List[string]]::new()
                foreach ($e in $entries) {
                    try { & (Join-Path $tools 'knowledge.ps1') -Root $tmpLedger -Today $pinnedToday -AddJson $e.Text -Idempotent | Out-Null }
                    catch { $bad.Add("line $($e.Num): $($_.Exception.Message)") }
                }
                if ($bad.Count) {
                    Write-Log 'ledger-invalid' @{ job = $job.id; errors = @($bad) }
                    throw "ledger-add.jsonl has $($bad.Count) invalid line(s): $($bad -join '; ')"
                }
            } finally { Remove-Item -LiteralPath $tmpLedger -Recurse -Force -ErrorAction SilentlyContinue }
            foreach ($e in $entries) {
                & (Join-Path $tools 'knowledge.ps1') -Root $Root -Today $pinnedToday -AddJson $e.Text -Idempotent | Out-Null
            }
            Add-UniquePath $job 'hostTouched' @('ledger.jsonl')
            $ledgerFile = Join-Path $Root 'ledger.jsonl'
            if (Test-Path -LiteralPath $ledgerFile -PathType Leaf) { Set-JobHash $job 'hostHashes' 'ledger.jsonl' (Get-FileSha256 $ledgerFile) }
        }
        Invoke-Step $job 'publish' {
            if ($job.verifiedReportHash) {
                if (!(Test-Path -LiteralPath $reportFile -PathType Leaf) -or (Get-FileSha256 $reportFile) -ne $job.verifiedReportHash) {
                    $job.steps['verify'] = 'todo'; Save-State
                    throw "reports/$date.html changed after verify; refusing to publish unverified draft"
                }
            }
            $beforePub = @(Get-Dirty)
            $global:LASTEXITCODE = 0
            $pubOut = @(& (Join-Path $tools 'publish-report.ps1') -Date $date)
            if ($LASTEXITCODE) { throw "publish-report.ps1 exited $LASTEXITCODE" }
            $newArchives = @(Get-Dirty | Where-Object { ($beforePub -notcontains $_) -and (($_ -replace '\\', '/') -match '^reports/\d{4}-\d{2}-\d{2}.*\.html$') -and (($_ -replace '\\', '/') -ne "reports/$date.html") })
            if ($newArchives) {
                Add-UniquePath $job 'publishArchives' $newArchives
                Add-UniquePath $job 'hostTouched' $newArchives
                foreach ($na in $newArchives) { $full = Join-Path $Root $na; if (Test-Path -LiteralPath $full -PathType Leaf) { Set-JobHash $job 'hostHashes' $na (Get-FileSha256 $full) } }
            }
            $installed = @($pubOut | Where-Object { $_ -is [string] -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -Last 1)
            $hashSource = if ($installed) { $installed[0] } else { $reportFile }
            if (!(Test-Path -LiteralPath $hashSource -PathType Leaf)) { throw "published report missing: $hashSource" }
            $pubHash = Get-FileSha256 $hashSource
            $job.publishedReportHash = $pubHash
            Set-JobHash $job 'hostHashes' "reports/$date.html" $pubHash
        }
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
        if ($job.kind -eq 'inbox' -and !$job.tampered) { try { Set-InboxMark $job '!' "$date blocked: $($job.error)" } catch { Write-Log 'inbox-mark-skip' @{ job = $job.id; error = $_.Exception.Message } } }
        # Never execute repo tools/notify.ps1 after a tamper event (notify.ps1 itself could be compromised).
        if (!$job.tampered) { Send-Toast 'AAA 需要你看一下' "$($job.id): $($job.error)" (Join-Path $Root "runs/$date.md") }
    }
    exit 1
} finally {
    # inner job try-catch finished; mutex released in outer finally
}
} finally {
    if ($locked) { try { $mutex.ReleaseMutex() } catch { } }
    $mutex.Dispose()
}
