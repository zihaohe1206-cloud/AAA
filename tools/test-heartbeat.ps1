#Requires -Version 7
# End-to-end test of tools/heartbeat.ps1 in a throwaway git repo with fake dispatch/discover/publish/knowledge scripts.
#   pwsh -NoProfile -File tools/test-heartbeat.ps1
# Wakes no real agent, spends no quota, shows no toast (-NoNotify). Keep ASCII.
$ErrorActionPreference = 'Stop'
$script:failures = 0; $script:total = 0
function Check([string] $Name, [bool] $Ok) { $script:total++; if ($Ok) { "PASS $Name" } else { $script:failures++; "FAIL $Name" } }
$utf8 = [Text.UTF8Encoding]::new($false)
$src = $PSScriptRoot

function New-Repo {
    $r = Join-Path ([IO.Path]::GetTempPath()) ('hb-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory "$r/tools/prompts", "$r/reports", "$r/runs", "$r/experiments/x" | Out-Null
    Copy-Item "$src/heartbeat.ps1", "$src/lead-key.ps1" "$r/tools/"
    Copy-Item "$src/prompts/*.md" "$r/tools/prompts/"
    Set-Content "$r/tools/check-docs.ps1" -Encoding utf8 -Value 'param($Root) "docs match the repository"'
    # Fake dispatch: obeys FAKE_MODE (ok / fail / nothing / empty / tamper / tamper-inbox / chinese / midrun-edits / bigfile), writes what a real agent would.
    Set-Content "$r/tools/dispatch.ps1" -Encoding utf8 -Value @'
param($Agent, $Kind, $PromptFile, $Dir, $Log, [switch] $Web, [switch] $Unattended, $ClaudeTools, $MaxEffort, $Check, $Effort)
$p = Get-Content -Raw $PromptFile
$d = Split-Path $Log
Add-Content (Join-Path $Dir '.agent/dispatch-calls.txt') "$Agent|$Unattended|$Web|$($p.Contains('unattended') -or $p.Contains([char]0x65E0))"
if ($env:FAKE_MODE -eq 'fail') { Set-Content "$d/agent-$Agent-1-medium.log" 'boom'; exit 1 }
if ($env:FAKE_MODE -eq 'nothing') { Set-Content "$d/agent-$Agent-1-medium.log" 'RESULT: NOTHING blocked'; exit 0 }
if ($env:FAKE_MODE -eq 'empty') { Set-Content "$d/agent-$Agent-1-medium.log" "RESULT:`nnext body line should not count"; exit 0 }
if ($env:FAKE_MODE -eq 'tamper') { Add-Content (Join-Path $Dir 'tools/knowledge.ps1') '# injected'; Add-Content (Join-Path $Dir 'experiments/x/out.txt') 'x' }
if ($env:FAKE_MODE -eq 'tamper-policy') { Add-Content (Join-Path $Dir 'AGENTS.md') '# poisoned'; Add-Content (Join-Path $Dir 'tools/image/serve.ps1') '# poisoned'; Set-Content "$d/agent-$Agent-1-medium.log" '{"result":"RESULT: ok"}'; exit 0 }
if ($env:FAKE_MODE -eq 'agenterr-agy' -and $Agent -eq 'agy') { Set-Content "$d/agent-agy-1-low.log" 'User location is not supported'; exit 4 }
if ($env:FAKE_MODE -eq 'quota2-first') { Set-Content $Log '{"agent":"agy","attempt":1,"status":"quota-stop"}'; exit 2 }
if ($env:FAKE_MODE -eq 'quota2-second') { Set-Content $Log ("{`"agent`":`"agy`",`"attempt`":1,`"status`":`"fail`"}`n{`"agent`":`"agy`",`"attempt`":2,`"status`":`"quota-stop`"}"); exit 2 }
if ($Kind -eq 'judge' -and $p -match 'VERDICT:') {
    if ($env:FAKE_VERIFY -eq 'tamper') { Add-Content (Join-Path $Dir 'reports/2026-11-30.html') '<!-- hacked -->' }
    $v = if ($env:FAKE_VERIFY -eq 'fail') { 'VERDICT: FAIL hallucinated benchmark' } else { 'VERDICT: PASS all claims verified' }
    Set-Content "$d/agent-$Agent-1-low.log" "{`"result`":`"$v\nRESULT: checked`"}"
    exit 0
}
if ($env:FAKE_MODE -eq 'tamper-inbox-edit') { Set-Content (Join-Path $Dir 'inbox.md') '# wiped'; Set-Content "$d/agent-$Agent-1-medium.log" '{"result":"RESULT: done"}'; exit 0 }
if ($env:FAKE_MODE -eq 'tamper-inbox-append') {
    if ($p -match 'reports/(\d{4}-\d{2}-\d{2})\.html') {
        $date = $Matches[1]
        Set-Content (Join-Path $Dir "reports/$date.html") "<meta name=`"aaa-daily-report`" content=`"$date`">"
    }
    Add-Content (Join-Path $Dir 'inbox.md') '- [ ] injected task'
    Set-Content "$d/agent-$Agent-1-medium.log" '{"result":"RESULT: daily ok"}'
    exit 0
}
if ($env:FAKE_MODE -eq 'chinese') {
    $name = 'experiments/x/notes ' + (-join [char[]] @(0x7B14, 0x8BB0)) + '.txt'   # space and Chinese in one path
    Set-Content -LiteralPath (Join-Path $Dir $name) 'n'
    git -C $Dir mv experiments/x/orig.md experiments/x/renamed.md 2>$null
    Set-Content "$d/agent-$Agent-1-medium.log" "user prompt echoed:`nRESULT: <one line>`nRESULT: NOTHING <why>`nwork...`nRESULT: plain done"
    exit 0
}
if ($env:FAKE_MODE -eq 'midrun-daily') {
    if ($p -match 'reports/(\d{4}-\d{2}-\d{2})\.html') {
        $date = $Matches[1]
        Set-Content (Join-Path $Dir "reports/$date.html") "<meta name=`"aaa-daily-report`" content=`"$date`">"
        Set-Content (Join-Path $Dir "runs/$date/ledger-add.jsonl") '{"url":"https://example.org/x","source":"HN","status":"read","note":"t"}'
    }
    # Simulate concurrent human edit at root AND background training log in experiments/ during the daily run:
    Set-Content (Join-Path $Dir 'human-midrun.txt') 'typed during run'
    Set-Content (Join-Path $Dir 'experiments/x/train.log') 'epoch 1'
    Set-Content "$d/agent-$Agent-1-medium.log" '{"result":"RESULT: daily done"}'
    exit 0
}
if ($env:FAKE_MODE -eq 'bigfile') {
    Set-Content (Join-Path $Dir 'experiments/x/small.md') 'ok'
    Set-Content (Join-Path $Dir 'experiments/x/train.log') 'background log'
    Set-Content (Join-Path $Dir 'outside-root.txt') 'disallowed'
    $bytes = New-Object byte[] (6 * 1024 * 1024)
    [IO.File]::WriteAllBytes((Join-Path $Dir 'experiments/x/huge.bin'), $bytes)
    Set-Content "$d/agent-$Agent-1-medium.log" '{"result":"RESULT: bigfile done"}'
    exit 0
}
if ($p -match 'reports/(\d{4}-\d{2}-\d{2})\.html') {
    $date = $Matches[1]
    Set-Content (Join-Path $Dir "reports/$date.html") "<meta name=`"aaa-daily-report`" content=`"$date`">"
    Set-Content (Join-Path $Dir "runs/$date/ledger-add.jsonl") '{"url":"https://example.org/x","source":"HN","status":"read","note":"t"}'
} else {
    Set-Content (Join-Path $Dir 'experiments/x/out.txt') 'did the inbox task'
}
Set-Content "$d/agent-$Agent-1-medium.log" '{"result":"work\nRESULT: fake done"}'
if ($Check) { Push-Location $Dir; & pwsh -NoProfile -Command $Check; $c = $LASTEXITCODE; Pop-Location; if ($c) { exit 1 } }
exit 0
'@
    Set-Content "$r/tools/publish-report.ps1" -Encoding utf8 -Value 'param($Date) if ($env:FAKE_PUBLISH -eq "fail") { exit 1 }; if ($env:FAKE_PUBLISH_ARCHIVE) { Set-Content (Join-Path (Split-Path $PSScriptRoot) "reports/$env:FAKE_PUBLISH_ARCHIVE") "archived" }; Add-Content (Join-Path (Split-Path $PSScriptRoot) ".agent/published.txt") $Date'
    Set-Content "$r/tools/knowledge.ps1" -Encoding utf8 -Value 'param($Root, $Today, $AddJson, [switch]$Idempotent, [switch]$DryRun) $base = if ($Root) { $Root } else { Split-Path $PSScriptRoot }; if (!$DryRun) { Add-Content (Join-Path $base "ledger.jsonl") $AddJson }'
    Set-Content "$r/tools/discover.ps1" -Encoding utf8 -Value 'param($OutDir) throw "discover should not run when merged.json exists"'
    Set-Content "$r/tools/merge-leads.ps1" -Encoding utf8 -Value 'param($Dir) throw "merge should not run"'
    Set-Content "$r/.gitignore" '.agent/'
    Set-Content "$r/AGENTS.md" 'rules'
    Set-Content "$r/USER.md" 'user'
    Set-Content "$r/METHOD.md" 'method'
    Set-Content "$r/CATALOG.md" 'catalog'
    Set-Content "$r/NEXT.md" 'next'
    New-Item -ItemType Directory -Force "$r/tools/image" | Out-Null
    Set-Content "$r/tools/image/serve.ps1" '# serve'
    Set-Content "$r/experiments/x/orig.md" 'orig'
    Set-Content "$r/ledger.jsonl" ''
    Set-Content "$r/inbox.md" "# inbox`n`n- [x] old done`n- [ ] write a note about X`n- [ ] second task`n"
    git -C $r init -q; git -C $r -c user.name=t -c user.email=t@t add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m init
    $r   # no repo identity on purpose: this machine has no global one either, heartbeat must supply it
}
function Tick($r, [string] $Now, [string] $Agent = 'claude', [switch] $WithFactCheck) {
    $global:LASTEXITCODE = 0
    $hbArgs = @('-NoProfile', '-File', "$r/tools/heartbeat.ps1", '-Root', $r, '-Now', $Now, '-Agent', $Agent, '-NoNotify')
    if (!$WithFactCheck) { $hbArgs += '-NoFactCheck' }
    $out = & pwsh @hbArgs 2>&1
    $code = $LASTEXITCODE
    if ($env:HB_DEBUG) { $out | ForEach-Object { "  | $_" } | Write-Host }
    $code
}
function State($r, $date) { Get-Content -Raw "$r/.agent/state/$date.json" | ConvertFrom-Json -AsHashtable }
$morning = '2026-11-29T22:30:00Z'   # 09:30 Sydney on 2026-11-30
$early = '2026-11-29T19:00:00Z'     # 06:00 Sydney on 2026-11-30, before the report hour

# 1. Before the report hour with an inbox item: the inbox job runs, is marked and committed alone.
$r = New-Repo
try {
    Set-Content "$r/unrelated.txt" 'user edit in progress'   # concurrent change: must not be committed
    Add-Content "$r/inbox.md" '- [ ] third task'               # the user just added a line: inbox.md is dirty before the job
    $code = Tick $r $early
    $s = State $r '2026-11-30'
    $job = $s.jobs.Values | Where-Object kind -eq 'inbox'
    $inbox = Get-Content -Raw "$r/inbox.md"
    $files = @(git -C $r show --name-only --format= HEAD)
    Check 'inbox job completes' ($code -eq 0 -and $job.complete -and $job.result -eq 'fake done')
    Check 'inbox line is ticked with the result, the next one left open' ($inbox -match '- \[x\] write a note about X -- 2026-11-30 claude: fake done' -and $inbox -match '- \[ \] second task')
    Check 'commit is authored as the agent' ((git -C $r log -1 --format='%an <%ae>') -eq 'Claude <claude@localhost>')
    Check 'commit holds only the job''s paths, not the concurrent edit' (($files -contains 'experiments/x/out.txt') -and ($files -contains 'inbox.md') -and ($files -notcontains 'unrelated.txt'))
    $call = @(Get-Content "$r/.agent/dispatch-calls.txt")[0]
    if ($env:HB_DEBUG) { Write-Host "  | call: $call" }
    Check 'agent was dispatched unattended with the unattended rules prepended' ($call -eq 'claude|True|True|True')
    $code2 = Tick $r $early
    Check 'second tick takes the second inbox item' ((Get-Content -Raw "$r/inbox.md") -match '- \[x\] second task')
    $code3 = Tick $r $early
    $log = Get-Content "$r/.agent/heartbeat.jsonl" | ConvertFrom-Json
    Check 'third tick takes the line the user added; inbox.md is committed with the marks' (((git -C $r show HEAD:inbox.md) -join "`n") -match '- \[x\] third task')
    $code4 = Tick $r $early
    $log = Get-Content "$r/.agent/heartbeat.jsonl" | ConvertFrom-Json
    Check 'fourth tick is idle and wakes nobody' ($code4 -eq 0 -and $log[-1].event -eq 'idle' -and @(Get-Content "$r/.agent/dispatch-calls.txt").Count -eq 3)
} finally { Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 2. Daily report after the report hour: write, ledger, publish, commit; merged.json present so no sampling.
$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    Set-Content "$r/runs/2026-11-30/discover-hn.json" '{"since":"2026-11-29T00:00:00.0000000+00:00","until":"2026-11-29T22:00:00.9703250+00:00"}'   # real shards use +00:00, which ConvertFrom-Json turns into local time
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m "earlier sampling"   # committed before the job, like a morning sample
    $code = Tick $r $morning
    $s = State $r '2026-11-30'
    $files = @(git -C $r show --name-only --format= HEAD)
    Check 'daily job completes all steps' ($code -eq 0 -and $s.jobs.daily.complete -and @($s.jobs.daily.steps.Values | Where-Object { $_ -ne 'done' }).Count -eq 0)
    Check 'daily published and ledger lines imported' ((Get-Content "$r/.agent/published.txt") -eq '2026-11-30' -and (Get-Content -Raw "$r/ledger.jsonl") -match 'example.org/x')
    Check 'daily commit has report, run folder and ledger' (($files -contains 'reports/2026-11-30.html') -and ($files -contains 'ledger.jsonl') -and ($files -contains 'runs/2026-11-30/ledger-add.jsonl') -and ($files -notcontains 'runs/2026-11-30/merged.json'))
    Check 'daily prompt carries the window from the HN shard' ((Get-Content -Raw (Get-ChildItem "$r/.agent/runs/*daily*/prompt.md" | Select-Object -First 1)) -match '2026-11-29 22:00:00')
} finally { Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 3. Publish fails: report already written, the next tick resumes at publish without waking the agent again.
$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    $env:FAKE_PUBLISH = 'fail'
    $c1 = Tick $r $morning
    $s1 = State $r '2026-11-30'
    $env:FAKE_PUBLISH = ''
    $c2 = Tick $r $morning
    $s2 = State $r '2026-11-30'
    Check 'publish failure leaves a breakpoint and a failed step' ($c1 -ne 0 -and $s1.jobs.daily.steps.publish -eq 'failed' -and (Get-Content -Raw "$r/runs/2026-11-30.md") -match 'heartbeat breakpoint')
    Check 'resume finishes without a second agent run' ($c2 -eq 0 -and $s2.jobs.daily.complete -and $s2.jobs.daily.attempts -eq 1 -and @(Get-Content "$r/.agent/dispatch-calls.txt").Count -eq 1)
} finally { $env:FAKE_PUBLISH = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 4. Agent keeps failing: stops after -MaxAttempts and the job is no longer due.
$r = New-Repo
try {
    $env:FAKE_MODE = 'fail'
    $codes = 1..4 | ForEach-Object { Tick $r $early }
    $env:FAKE_MODE = ''
    $s = State $r '2026-11-30'
    $calls = @(Get-Content "$r/.agent/dispatch-calls.txt")
    # Two inbox items, two runs each, then nothing is due.
    Check 'failing agent capped at MaxAttempts per job' ($calls.Count -eq 4 -and @($s.jobs.Values | Where-Object { $_.attempts -eq 2 -and !$_.complete }).Count -eq 2)
    $plan = & "$r/tools/heartbeat.ps1" -Root $r -Now $early -Plan
    Check 'blocked jobs are not due any more' ($plan.due -eq 'nothing')
    $env:FAKE_MODE = 'nothing'
    $r2 = New-Repo
    $c = Tick $r2 $early
    Check 'RESULT: NOTHING counts as a failure, the inbox line stays open' ($c -ne 0 -and (Get-Content -Raw "$r2/inbox.md") -match '- \[ \] write a note about X')
    Remove-Item -LiteralPath $r2 -Recurse -Force -ErrorAction SilentlyContinue
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 5. Agent rewrites a script heartbeat runs afterwards: the job stops before running it, no commit.
$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m sample
    $head = git -C $r rev-parse HEAD
    $env:FAKE_MODE = 'tamper'
    $c = Tick $r $morning
    $env:FAKE_MODE = ''
    $s = State $r '2026-11-30'
    Check 'protected-file change stops the job before ledger/publish and blocks it' ($c -ne 0 -and @($s.jobs.daily.tampered -replace '/', '\') -contains 'tools\knowledge.ps1' -and !(Test-Path "$r/.agent/published.txt") -and (git -C $r rev-parse HEAD) -eq $head -and (& "$r/tools/heartbeat.ps1" -Root $r -Now $morning -Plan).due -ne 'daily')
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 6. Paths with spaces and Chinese, a rename, and a codex-style plain log that echoes the prompt template.
$r = New-Repo
try {
    $env:FAKE_MODE = 'chinese'
    $c = Tick $r $early
    $env:FAKE_MODE = ''
    $files = @(git -C $r -c core.quotepath=false show --no-renames --name-only --format= HEAD)
    $zh = 'experiments/x/notes ' + (-join [char[]] @(0x7B14, 0x8BB0)) + '.txt'
    $s = State $r '2026-11-30'
    $job = $s.jobs.Values | Where-Object kind -eq 'inbox'
    Check 'Chinese/space path and both sides of a rename are committed' ($c -eq 0 -and ($files -contains $zh) -and ($files -contains 'experiments/x/renamed.md') -and ($files -contains 'experiments/x/orig.md') -and !(git -C $r status --porcelain))
    Check 'RESULT ignores echoed template lines and takes the agent''s last line' ($job.result -eq 'plain done')
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 7. No agent has quota: not a failure, no breakpoint; a blocked inbox item is marked [!] and not retried tomorrow.
$r = New-Repo
try {
    Set-Content "$r/tools/quota.ps1" -Encoding utf8 -Value 'param([switch] $Json) ''[{"agent":"codex","5h":3,"week":40,"usable":false}]'''
    $c = Tick $r $early ''
    $s = State $r '2026-11-30'
    $job = $s.jobs.Values | Where-Object kind -eq 'inbox'
    Check 'out of quota: exit 0, no failure counted, no breakpoint' ($c -eq 0 -and $job.failures -eq 0 -and $job.attempts -eq 0 -and !(Test-Path "$r/runs/2026-11-30.md"))
    $env:FAKE_MODE = 'fail'
    1..2 | ForEach-Object { Tick $r $early } | Out-Null
    $env:FAKE_MODE = ''
    $inbox = Get-Content -Raw "$r/inbox.md"
    $next = & "$r/tools/heartbeat.ps1" -Root $r -Now '2026-11-30T19:00:00Z' -Plan   # next morning, fresh state file
    Check 'blocked inbox item becomes [!] and is skipped on later days' ($inbox -match '- \[!\] write a note about X -- 2026-11-30 blocked' -and $next.task -eq 'second task')
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 8. P0-1: Modifying existing inbox.md lines stops as tampered; appending a new line during run quarantines it as [?].
$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m sample
    $head = git -C $r rev-parse HEAD
    $env:FAKE_MODE = 'tamper-inbox-edit'
    $c = Tick $r $morning
    $env:FAKE_MODE = ''
    $s = State $r '2026-11-30'
    Check 'modifying existing inbox.md lines is stopped as tampered' ($c -ne 0 -and @($s.jobs.daily.tampered) -contains 'inbox.md' -and (git -C $r rev-parse HEAD) -eq $head)
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m sample
    $env:FAKE_MODE = 'tamper-inbox-append'
    $c = Tick $r $morning
    $env:FAKE_MODE = ''
    $inbox = Get-Content -Raw "$r/inbox.md"
    $log = Get-Content "$r/.agent/heartbeat.jsonl" | ConvertFrom-Json
    $qRow = $log | Where-Object event -eq 'inbox-quarantine' | Select-Object -Last 1
    Check 'appended inbox line during run is quarantined as [?] without killing daily' ($c -eq 0 -and $inbox -match '- \[\?\] injected task' -and $inbox -notmatch '- \[ \] injected task' -and $null -ne $qRow)
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 9. P0-1 & P0-2: Set-InboxMark throws on missing line; unfinished inbox (mark=done, commit=failed) resumes first.
$r = New-Repo
try {
    $stDir = "$r/.agent/state"; New-Item -ItemType Directory -Force $stDir | Out-Null
    $task = 'deleted task line'
    $sha = [Security.Cryptography.SHA1]::Create()
    $jid = 'inbox-' + ([BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($task))) -replace '-', '').Substring(0, 10).ToLower()
    $sha.Dispose()
    $stObj = @{ jobs = @{ $jid = @{ id = $jid; kind = 'inbox'; task = $task; agent = 'claude'; result = 'ok'; attempts = 1; failures = 0; complete = $false; steps = @{ run = 'done'; mark = 'todo'; commit = 'todo'; notify = 'todo' }; before = @(); touched = @(); hostTouched = @(); started = '2026-11-30T06:00:00+11:00' } } }
    Set-Content "$stDir/2026-11-30.json" ($stObj | ConvertTo-Json -Depth 8) -Encoding utf8
    $cMissing = Tick $r $early
    $sMissing = State $r '2026-11-30'
    Check 'Set-InboxMark throws when target line is missing' ($cMissing -ne 0 -and $sMissing.jobs[$jid].steps.mark -eq 'failed' -and $sMissing.jobs[$jid].error -match 'inbox line not found')
} finally { Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

$r = New-Repo
try {
    Set-Content "$r/experiments/x/resumed.md" 'resumed artifact'
    $sha = [Security.Cryptography.SHA256]::Create()
    $fHash = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes("$r/experiments/x/resumed.md")))
    $sha.Dispose()
    $stDir = "$r/.agent/state"; New-Item -ItemType Directory -Force $stDir | Out-Null
    $stObj = @{ jobs = @{ 'inbox-aaaa111111' = @{ id = 'inbox-aaaa111111'; kind = 'inbox'; task = 'old done'; agent = 'claude'; result = 'ok'; attempts = 1; failures = 1; complete = $false; steps = @{ run = 'done'; mark = 'done'; commit = 'failed'; notify = 'todo' }; before = @(); touched = @('experiments/x/resumed.md'); touchedHashes = @{ 'experiments/x/resumed.md' = $fHash }; hostTouched = @(); started = '2026-11-30T06:00:00+11:00' } } }
    Set-Content "$stDir/2026-11-30.json" ($stObj | ConvertTo-Json -Depth 8) -Encoding utf8
    $cRes = Tick $r $early
    $sRes = State $r '2026-11-30'
    $files = @(git -C $r show --name-only --format= HEAD)
    Check 'unfinished inbox job (mark=done, commit=failed) resumes before new tasks' ($cRes -eq 0 -and $sRes.jobs['inbox-aaaa111111'].complete -and ($files -contains 'experiments/x/resumed.md') -and (Get-Content -Raw "$r/inbox.md") -match '- \[ \] write a note about X')
} finally { Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 10. P0-2: Daily run skips concurrent human/background files outside allowlist, and commits publisher archives.
$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m sample
    $env:FAKE_MODE = 'midrun-daily'
    $env:FAKE_PUBLISH_ARCHIVE = '2026-11-29.html'
    $c = Tick $r $morning
    $env:FAKE_MODE = ''; $env:FAKE_PUBLISH_ARCHIVE = ''
    $files = @(git -C $r show --name-only --format= HEAD)
    $log = Get-Content "$r/.agent/heartbeat.jsonl" | ConvertFrom-Json
    $skipRow = $log | Where-Object event -eq 'commit-skipped' | Select-Object -Last 1
    Check 'daily skips mid-run human & background files, commits report + archive' ($c -eq 0 -and ($files -contains 'reports/2026-11-30.html') -and ($files -contains 'reports/2026-11-29.html') -and ($files -notcontains 'human-midrun.txt') -and ($files -notcontains 'experiments/x/train.log') -and $null -ne $skipRow)
} finally { $env:FAKE_MODE = ''; $env:FAKE_PUBLISH_ARCHIVE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 11. P0-2: Inbox skips >5MB, *.log, and outside-allowlist files; between-tick human edit to agent file is skipped.
$r = New-Repo
try {
    $env:FAKE_MODE = 'bigfile'
    $c = Tick $r $early
    $env:FAKE_MODE = ''
    $files = @(git -C $r show --name-only --format= HEAD)
    $log = Get-Content "$r/.agent/heartbeat.jsonl" | ConvertFrom-Json
    $skipRow = $log | Where-Object event -eq 'commit-skipped' | Select-Object -Last 1
    Check 'inbox commits experiments small file, skips >5MB, *.log, and outside-allowlist files' ($c -eq 0 -and ($files -contains 'experiments/x/small.md') -and ($files -notcontains 'outside-root.txt') -and ($files -notcontains 'experiments/x/huge.bin') -and ($files -notcontains 'experiments/x/train.log') -and $null -ne $skipRow)
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m sample
    $env:FAKE_PUBLISH = 'fail'
    $c1 = Tick $r $morning
    $env:FAKE_PUBLISH = ''
    # Human edits ledger-add.jsonl between ticks after write finished: must not be committed with agent attribution!
    Add-Content "$r/runs/2026-11-30/ledger-add.jsonl" '{"human":"edit"}'
    $c2 = Tick $r $morning
    $files = @(git -C $r show --name-only --format= HEAD)
    Check 'between-tick human edit to agent-touched file is skipped at commit' ($c1 -ne 0 -and $c2 -eq 0 -and ($files -contains 'reports/2026-11-30.html') -and ($files -notcontains 'runs/2026-11-30/ledger-add.jsonl'))
} finally { $env:FAKE_PUBLISH = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 12. P0-3: Empty RESULT: followed by normal body text fails and leaves inbox unchecked.
$r = New-Repo
try {
    $head = git -C $r rev-parse HEAD
    $env:FAKE_MODE = 'empty'
    $c = Tick $r $early
    $env:FAKE_MODE = ''
    Check 'empty RESULT followed by text fails and does not tick inbox or commit' ($c -ne 0 -and (Get-Content -Raw "$r/inbox.md") -match '- \[ \] write a note about X' -and (git -C $r rev-parse HEAD) -eq $head)
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 13. P1-5: Modifying AGENTS.md or tools/image/serve.ps1 is caught as tampered.
$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m sample
    $env:FAKE_MODE = 'tamper-policy'
    $c = Tick $r $morning
    $env:FAKE_MODE = ''
    $s = State $r '2026-11-30'
    Check 'AGENTS.md and tools/image/serve.ps1 are protected against tampering' ($c -ne 0 -and (@($s.jobs.daily.tampered -replace '/', '\') -contains 'AGENTS.md') -and (@($s.jobs.daily.tampered -replace '/', '\') -contains 'tools\image\serve.ps1'))
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 14. P1-7: verify blocks unlogged URLs (including unquoted href & unlogged GitHub tag subpath), resets write on FAIL, catches verifier tamper and post-verify draft mutation.
$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    Set-Content "$r/reports/2026-11-30.html" '<meta name="aaa-daily-report" content="2026-11-30"><!-- <a href="https://comment.example/ok">c</a> --><a href=https://github.com/org/repo/releases/tag/v2>v2</a>'
    Set-Content "$r/runs/2026-11-30/ledger-add.jsonl" '{"url":"https://github.com/org/repo/releases/tag/v1","source":"HN","status":"read","note":"v1 only"}'
    $stDir = "$r/.agent/state"; New-Item -ItemType Directory -Force $stDir | Out-Null
    $stObj = @{ jobs = @{ daily = @{ id = 'daily'; kind = 'daily'; agent = 'agy'; result = 'done'; attempts = 1; failures = 0; complete = $false; steps = @{ sample = 'done'; write = 'done'; verify = 'todo'; ledger = 'todo'; publish = 'todo'; commit = 'todo'; notify = 'todo' }; before = @(); touched = @('reports/2026-11-30.html'); hostTouched = @() } } }
    Set-Content "$stDir/2026-11-30.json" ($stObj | ConvertTo-Json -Depth 8) -Encoding utf8
    $cBadLink = Tick $r $morning
    $sBadLink = State $r '2026-11-30'
    Check 'verify rejects unquoted unlogged GitHub subpath URL and resets write to todo' ($cBadLink -ne 0 -and $sBadLink.jobs.daily.steps.verify -eq 'failed' -and $sBadLink.jobs.daily.steps.write -eq 'todo' -and $sBadLink.jobs.daily.error -match 'releases/tag/v2' -and !(Test-Path "$r/.agent/published.txt"))
} finally { Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

$r = New-Repo
try {
    Set-Content "$r/tools/quota.ps1" -Encoding utf8 -Value 'param([switch]$Json) ''[{"agent":"agy","5h":90,"week":80,"usable":true},{"agent":"codex","5h":70,"week":60,"usable":true}]'''
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m sample
    $env:FAKE_VERIFY = 'fail'
    $cFail = Tick $r $morning '' -WithFactCheck
    $sFail = State $r '2026-11-30'
    $pubAfterFail = Test-Path "$r/.agent/published.txt"
    $env:FAKE_VERIFY = 'pass'
    $cPass = Tick $r $morning '' -WithFactCheck
    $sPass = State $r '2026-11-30'
    $env:FAKE_VERIFY = ''
    $p1 = Get-Content -Raw "$r/.agent/runs/2026-11-30-daily-1/prompt.md"
    $p2 = Get-Content -Raw "$r/.agent/runs/2026-11-30-daily-2/prompt.md"
    Check 'cross-agent fact-check FAIL resets write with feedback, PASS rewrites & publishes via distinct verifier (no false incomplete warning)' ($cFail -ne 0 -and $sFail.jobs.daily.steps.write -eq 'todo' -and !$pubAfterFail -and $cPass -eq 0 -and $sPass.jobs.daily.complete -and $sPass.jobs.daily.attempts -eq 2 -and $sPass.jobs.daily.agent -eq 'agy' -and $sPass.jobs.daily.verifyAgent -eq 'codex' -and $p1 -notmatch ([regex]::Unescape('\u91C7\u96C6\u672A\u5B8C\u6574')) -and $p2 -match 'hallucinated benchmark')
} finally { $env:FAKE_VERIFY = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

$r = New-Repo
try {
    Set-Content "$r/tools/quota.ps1" -Encoding utf8 -Value 'param([switch]$Json) ''[{"agent":"agy","5h":90,"week":80,"usable":true},{"agent":"codex","5h":70,"week":60,"usable":true}]'''
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m sample
    $env:FAKE_VERIFY = 'tamper'
    $cVT = Tick $r $morning '' -WithFactCheck
    $env:FAKE_VERIFY = ''
    $sVT = State $r '2026-11-30'
    Check 'verifier modifying report HTML halts repo with tampered.lock' ($cVT -ne 0 -and (@($sVT.jobs.daily.tampered) -contains 'reports/2026-11-30.html') -and (Test-Path "$r/.agent/tampered.lock"))
} finally { $env:FAKE_VERIFY = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

$r = New-Repo
try {
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m sample
    $env:FAKE_PUBLISH = 'fail'
    $cP1 = Tick $r $morning
    $env:FAKE_PUBLISH = ''
    Add-Content "$r/reports/2026-11-30.html" '<a href="https://sneaky.example/x">x</a>'
    $cP2 = Tick $r $morning
    $sP2 = State $r '2026-11-30'
    Check 'editing report after verify fails publish and forces re-verification' ($cP1 -ne 0 -and $cP2 -ne 0 -and $sP2.jobs.daily.steps.verify -eq 'todo' -and $sP2.jobs.daily.error -match 'changed after verify')
} finally { $env:FAKE_PUBLISH = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 15. P1-8: Named Mutex held by another process blocks concurrent tick with 'locked' before mutating state.
$r = New-Repo
try {
    $sha = [Security.Cryptography.SHA256]::Create()
    $mName = 'Local\AAA-Heartbeat-' + ([BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes(((Resolve-Path $r).Path).ToLowerInvariant()))) -replace '-', '').Substring(0, 16)
    $sha.Dispose()
    $held = [Threading.Mutex]::new($false, $mName)
    $got = $held.WaitOne(0)
    try {
        $cLocked = Tick $r $early
        $log = Get-Content "$r/.agent/heartbeat.jsonl" | ConvertFrom-Json
        Check 'named Mutex blocks overlapping tick with locked event before touching state' ($got -and $cLocked -eq 0 -and $log[-1].event -eq 'locked' -and !(Test-Path "$r/.agent/state/2026-11-30.json"))
    } finally { if ($got) { $held.ReleaseMutex() }; $held.Dispose() }
} finally { Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 16. P1-9: dispatch exit 2 before attempt 1 rolls back attempts and counts 0 failures; exit 2 after attempt 1 counts as failure.
$r = New-Repo
try {
    $env:FAKE_MODE = 'quota2-first'
    $cQ1 = Tick $r $early
    $sQ1 = State $r '2026-11-30'
    $j1 = $sQ1.jobs.Values | Where-Object kind -eq 'inbox'
    $env:FAKE_MODE = 'quota2-second'
    $cQ2 = Tick $r $early
    $sQ2 = State $r '2026-11-30'
    $j2 = $sQ2.jobs.Values | Where-Object kind -eq 'inbox'
    $env:FAKE_MODE = ''
    Check 'dispatch exit 2 before attempt 1 defers cleanly (0 attempts/failures); after attempt 1 counts failure' ($cQ1 -eq 0 -and $j1.attempts -eq 0 -and $j1.failures -eq 0 -and $cQ2 -ne 0 -and $j2.attempts -eq 1 -and $j2.failures -eq 1)
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 16b. Agent error (dispatch exit 4, e.g. agy "User location is not supported", 2026-12-06): the next attempt picks another agent.
$r = New-Repo
try {
    Set-Content "$r/tools/quota.ps1" -Encoding utf8 -Value 'param([switch]$Json) ''[{"agent":"agy","5h":99,"week":99,"usable":true},{"agent":"claude","5h":70,"week":60,"usable":true}]'''
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m quota
    $env:FAKE_MODE = 'agenterr-agy'
    $cE1 = Tick $r $early ''
    $cE2 = Tick $r $early ''
    $env:FAKE_MODE = ''
    $agents = @(Get-Content "$r/.agent/dispatch-calls.txt" | ForEach-Object { ($_ -split '\|')[0] })
    Check 'after an agent error (exit 4) the next attempt goes to another usable agent' ($cE1 -ne 0 -and $agents.Count -ge 2 -and $agents[0] -eq 'agy' -and $agents[1] -eq 'claude')
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 17. P1-11: Nested historical discover-hn.json wins over older top-level shard; partial sample does not advance last-sample.json.
$r = New-Repo
try {
    New-Item -ItemType Directory -Force "$r/runs/2026-11-29/0900", "$r/runs/2026-11-30/sub" | Out-Null
    Set-Content "$r/runs/2026-11-29/discover-hn.json" '{"since":"2026-11-28T00:00:00+00:00","until":"2026-11-28T18:04:51+00:00","interest":["old"]}'
    Set-Content "$r/runs/2026-11-29/0900/discover-hn.json" '{"since":"2026-11-28T18:04:51+00:00","until":"2026-11-28T21:56:42+00:00","interest":["nested"]}'
    Set-Content "$r/runs/2026-11-30/sub/discover-hn.json" '{"since":"2026-11-29T00:00:00+00:00","until":"2026-11-29T23:59:00+00:00","interest":["today-must-ignore"]}'
    Set-Content "$r/runs/2026-11-30/sub/sample-summary.json" '{"complete":false,"failed":["HN"],"partial":[]}'
    Set-Content "$r/tools/discover.ps1" -Encoding utf8 -Value @'
param($Since, $Until, $Interest, $OutDir, [switch]$HNStories, [switch]$HNBroad, [switch]$Lobsters, [switch]$Feeds, [switch]$V2EXWide, [switch]$Reddit, [switch]$RedditWide, [switch]$YouTube, [switch]$GitHubTrending, [switch]$SkillsTrending, [switch]$Trendshift)
New-Item -ItemType Directory -Force $OutDir | Out-Null
Set-Content (Join-Path $OutDir 'discover-hn.json') (@{ since = $Since.ToUniversalTime().ToString('o'); until = $Until.ToUniversalTime().ToString('o'); interest = @($Interest); leads = @() } | ConvertTo-Json -Compress)
Set-Content (Join-Path $OutDir 'sample-summary.json') (@{ complete = $false; failed = @('Reddit'); partial = @() } | ConvertTo-Json -Compress)
'@
    Set-Content "$r/tools/merge-leads.ps1" -Encoding utf8 -Value 'param($Dir) Set-Content (Join-Path $Dir "merged.json") ''{"leads":[]}'''
    git -C $r add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m shards
    $cSamp = Tick $r $morning
    $sSamp = State $r '2026-11-30'
    $promptTxt = Get-Content -Raw (Get-ChildItem "$r/.agent/runs/*daily*/prompt.md" | Select-Object -First 1)
    # Next day (2026-12-01): yesterday's incomplete 2026-11-30 shard must be skipped so checkpoint stays at 2026-11-28 21:56:42.
    $cNextDay = Tick $r '2026-11-30T22:30:00Z'
    $sNextDay = State $r '2026-12-01'
    Check 'nested checkpoint wins, today subdirs ignored, incomplete sample keeps checkpoint across next day and warns prompt' ($cSamp -eq 0 -and $sSamp.jobs.daily.since -eq '2026-11-28 21:56:42' -and !(Test-Path "$r/runs/last-sample.json") -and $promptTxt -match 'Reddit' -and $cNextDay -eq 0 -and $sNextDay.jobs.daily.since -eq '2026-11-28 21:56:42')
} finally { Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 18. P1-12: Real knowledge.ps1 validation rejects whole batch on bad parked line (0 appended), retry imports idempotently.
$r = New-Repo
try {
    Copy-Item "$src/knowledge.ps1", "$src/lead-key.ps1" "$r/tools/"
    New-Item -ItemType Directory "$r/runs/2026-11-30" | Out-Null
    Set-Content "$r/runs/2026-11-30/merged.json" '{"leads":[]}'
    Set-Content "$r/reports/2026-11-30.html" '<meta name="aaa-daily-report" content="2026-11-30">'
    Set-Content "$r/runs/2026-11-30/ledger-add.jsonl" ("{`"url`":`"https://good.example/1`",`"source`":`"HN`",`"status`":`"read`",`"note`":`"ok`"}`n{`"url`":`"https://bad.example/2`",`"source`":`"HN`",`"status`":`"parked`",`"note`":`"missing reopen`"}")
    $stDir = "$r/.agent/state"; New-Item -ItemType Directory -Force $stDir | Out-Null
    $stObj = @{ jobs = @{ daily = @{ id = 'daily'; kind = 'daily'; agent = 'claude'; result = 'done'; attempts = 1; failures = 0; complete = $false; steps = @{ sample = 'done'; write = 'done'; verify = 'done'; ledger = 'todo'; publish = 'todo'; commit = 'todo'; notify = 'todo' }; before = @(); touched = @('reports/2026-11-30.html'); hostTouched = @() } } }
    Set-Content "$stDir/2026-11-30.json" ($stObj | ConvertTo-Json -Depth 8) -Encoding utf8
    $cLedBad = Tick $r $morning
    $sLedBad = State $r '2026-11-30'
    $ledgerAfterBad = (Get-Content -Raw "$r/ledger.jsonl").Trim()
    # Fix line 2 and pre-insert line 1 with pinned Sydney date 2026-11-30 to verify idempotent retry does not duplicate line 1:
    & "$r/tools/knowledge.ps1" -Root $r -Today ([datetime]'2026-11-30') -AddJson '{"url":"https://good.example/1","source":"HN","status":"read","note":"ok"}' | Out-Null
    Set-Content "$r/runs/2026-11-30/ledger-add.jsonl" ("{`"url`":`"https://good.example/1`",`"source`":`"HN`",`"status`":`"read`",`"note`":`"ok`"}`n{`"url`":`"https://bad.example/2`",`"source`":`"HN`",`"status`":`"parked`",`"note`":`"has reopen`",`"reopen`":`"v2`"}")
    $cLedOk = Tick $r $morning
    $ledgerLines = @([IO.File]::ReadAllLines("$r/ledger.jsonl") | Where-Object { $_.Trim() })
    Check 'ledger step fails atomically on invalid line (0 written) and retries idempotently without duplicates' ($cLedBad -ne 0 -and $sLedBad.jobs.daily.steps.ledger -eq 'failed' -and !$ledgerAfterBad -and $cLedOk -eq 0 -and $ledgerLines.Count -eq 2)
} finally { Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# Two machines share origin: before deciding due work a tick fetches, fast-forwards a clean tree, and counts a report
# that is only on the upstream branch (2026-12-02). A bare repo plays GitHub, a second clone plays the other machine.
function New-SharedPair {
    $r = New-Repo
    Set-Content "$r/inbox.md" "# inbox`n"   # nothing else due, so the only possible job is the daily
    git -C $r -c user.name=t -c user.email=t@t commit -q -am 'empty inbox'
    $br = (git -C $r branch --show-current).Trim()
    $bare = "$r-origin.git"
    git init -q --bare --initial-branch=$br $bare
    git -C $r remote add origin $bare
    git -C $r push -q -u origin $br 2>$null
    $other = "$r-other"
    git clone -q $bare $other 2>$null
    @{ r = $r; bare = $bare; other = $other }
}
function Push-OtherReport($pair, [string] $Date) {
    New-Item -ItemType Directory -Force "$($pair.other)/reports" | Out-Null   # empty dirs are not cloned
    Set-Content "$($pair.other)/reports/$Date.html" "<meta name=`"aaa-daily-report`" content=`"$Date`">"
    git -C $pair.other add -A
    git -C $pair.other -c user.name=o -c user.email=o@o commit -q -m "other machine report $Date"
    git -C $pair.other push -q 2>$null
}
$pair = New-SharedPair
try {
    Push-OtherReport $pair '2026-11-30'
    $c = Tick $pair.r $morning
    $log = Get-Content "$($pair.r)/.agent/heartbeat.jsonl" | ConvertFrom-Json
    $sync = @($log | Where-Object event -eq 'sync')
    Check 'clean tree: tick fast-forwards the other machine''s report and stays idle' ($c -eq 0 -and (Test-Path "$($pair.r)/reports/2026-11-30.html") -and $sync.Count -eq 1 -and $sync[0].result -eq 'pulled' -and $log[-1].event -eq 'idle' -and !(Test-Path "$($pair.r)/.agent/dispatch-calls.txt"))
} finally { foreach ($d in $pair.r, $pair.bare, $pair.other) { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue } }
$pair = New-SharedPair
try {
    Push-OtherReport $pair '2026-11-30'
    Set-Content "$($pair.r)/scratch.txt" 'user is typing'   # dirty tree: no fast-forward
    $head = git -C $pair.r rev-parse HEAD
    $c = Tick $pair.r $morning
    $log = Get-Content "$($pair.r)/.agent/heartbeat.jsonl" | ConvertFrom-Json
    $plan = & "$($pair.r)/tools/heartbeat.ps1" -Root $pair.r -Now $morning -Plan
    Check 'dirty tree: no merge, but the upstream report still stops a second daily' ($c -eq 0 -and (git -C $pair.r rev-parse HEAD) -eq $head -and !(Test-Path "$($pair.r)/reports/2026-11-30.html") -and (Get-Content -Raw "$($pair.r)/scratch.txt").Trim() -eq 'user is typing' -and @($log | Where-Object event -eq 'sync')[0].result -eq 'dirty' -and $log[-1].event -eq 'idle' -and !(Test-Path "$($pair.r)/.agent/dispatch-calls.txt") -and $plan.due -eq 'nothing')
} finally { foreach ($d in $pair.r, $pair.bare, $pair.other) { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue } }
$pair = New-SharedPair
try {
    $plan = & "$($pair.r)/tools/heartbeat.ps1" -Root $pair.r -Now $morning -Plan
    Check 'no report anywhere: the daily is still due with an upstream configured' ($plan.due -eq 'daily')
} finally { foreach ($d in $pair.r, $pair.bare, $pair.other) { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue } }

$pair = New-SharedPair
try {
    Remove-Item -LiteralPath $pair.bare -Recurse -Force   # origin unreachable
    $c = Tick $pair.r $morning
    $log = Get-Content "$($pair.r)/.agent/heartbeat.jsonl" | ConvertFrom-Json
    $sync = @($log | Where-Object event -eq 'sync')
    Check 'fetch failure logs a reason, not just fetch-failed' ($sync.Count -ge 1 -and $sync[0].result -eq 'fetch-failed' -and [string]$sync[0].error -match '\S')
} finally { foreach ($d in $pair.r, $pair.bare, $pair.other) { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue } }

Check 'heartbeat.ps1 parses' ($null -eq (& { $e = $null; [void][Management.Automation.Language.Parser]::ParseFile("$src/heartbeat.ps1", [ref]$null, [ref]$e); if ($e.Count) { $e } }))
if ($script:failures) { throw "$script:failures of $script:total checks failed" }
"all $script:total checks passed"
