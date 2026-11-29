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
    New-Item -ItemType Directory "$r/tools/prompts", "$r/reports", "$r/runs" | Out-Null
    Copy-Item "$src/heartbeat.ps1" "$r/tools/"
    Copy-Item "$src/prompts/*.md" "$r/tools/prompts/"
    # Fake dispatch: obeys FAKE_MODE (ok / fail / nothing), writes what a real agent would, logs a RESULT line.
    Set-Content "$r/tools/dispatch.ps1" -Encoding utf8 -Value @'
param($Agent, $Kind, $PromptFile, $Dir, $Log, [switch] $Web, [switch] $Unattended, $ClaudeTools, $MaxEffort, $Check, $Effort)
$p = Get-Content -Raw $PromptFile
$d = Split-Path $Log
Add-Content (Join-Path $Dir '.agent/dispatch-calls.txt') "$Agent|$Unattended|$Web|$($p.Contains('unattended') -or $p.Contains([char]0x65E0))"
if ($env:FAKE_MODE -eq 'fail') { Set-Content "$d/agent-$Agent-1-medium.log" 'boom'; exit 1 }
if ($env:FAKE_MODE -eq 'nothing') { Set-Content "$d/agent-$Agent-1-medium.log" 'RESULT: NOTHING blocked'; exit 0 }
if ($env:FAKE_MODE -eq 'tamper') { Add-Content (Join-Path $Dir 'tools/knowledge.ps1') '# injected'; Add-Content (Join-Path $Dir 'experiments-out.txt') 'x' }
if ($env:FAKE_MODE -eq 'chinese') {
    $name = 'notes ' + (-join [char[]] @(0x7B14, 0x8BB0)) + '.txt'   # space and Chinese in one path
    Set-Content -LiteralPath (Join-Path $Dir $name) 'n'
    git -C $Dir mv NEXT.md NEXT-renamed.md 2>$null
    Set-Content "$d/agent-$Agent-1-medium.log" "user prompt echoed:`nRESULT: <one line>`nRESULT: NOTHING <why>`nwork...`nRESULT: plain done"
    exit 0
}
if ($p -match 'reports/(\d{4}-\d{2}-\d{2})\.html') {
    $date = $Matches[1]
    Set-Content (Join-Path $Dir "reports/$date.html") "<meta name=`"aaa-daily-report`" content=`"$date`">"
    Set-Content (Join-Path $Dir "runs/$date/ledger-add.jsonl") '{"url":"https://example.org/x","source":"HN","status":"read","note":"t"}'
} else {
    Set-Content (Join-Path $Dir 'experiments-out.txt') 'did the inbox task'
}
Set-Content "$d/agent-$Agent-1-medium.log" '{"result":"work\nRESULT: fake done"}'
if ($Check) { Push-Location $Dir; & pwsh -NoProfile -Command $Check; $c = $LASTEXITCODE; Pop-Location; if ($c) { exit 1 } }
exit 0
'@
    Set-Content "$r/tools/publish-report.ps1" -Encoding utf8 -Value 'param($Date) if ($env:FAKE_PUBLISH -eq "fail") { exit 1 }; Add-Content (Join-Path (Split-Path $PSScriptRoot) ".agent/published.txt") $Date'
    Set-Content "$r/tools/knowledge.ps1" -Encoding utf8 -Value 'param($AddJson) Add-Content (Join-Path (Split-Path $PSScriptRoot) "ledger.jsonl") $AddJson'
    Set-Content "$r/tools/discover.ps1" -Encoding utf8 -Value 'param($OutDir) throw "discover should not run when merged.json exists"'
    Set-Content "$r/tools/merge-leads.ps1" -Encoding utf8 -Value 'param($Dir) throw "merge should not run"'
    Set-Content "$r/.gitignore" '.agent/'
    Set-Content "$r/NEXT.md" 'next'
    Set-Content "$r/ledger.jsonl" ''
    Set-Content "$r/inbox.md" "# inbox`n`n- [x] old done`n- [ ] write a note about X`n- [ ] second task`n"
    git -C $r init -q; git -C $r -c user.name=t -c user.email=t@t add -A; git -C $r -c user.name=t -c user.email=t@t commit -q -m init
    $r   # no repo identity on purpose: this machine has no global one either, heartbeat must supply it
}
function Tick($r, [string] $Now, [string] $Agent = 'claude') {
    $global:LASTEXITCODE = 0
    $out = & pwsh -NoProfile -File "$r/tools/heartbeat.ps1" -Root $r -Now $Now -Agent $Agent -NoNotify 2>&1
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
    Check 'commit holds only the job''s paths, not the concurrent edit' (($files -contains 'experiments-out.txt') -and ($files -contains 'inbox.md') -and ($files -notcontains 'unrelated.txt'))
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
    Check 'protected-file change stops the job before ledger/publish and blocks it' ($c -ne 0 -and @($s.jobs.daily.tampered) -contains 'tools\knowledge.ps1' -and !(Test-Path "$r/.agent/published.txt") -and (git -C $r rev-parse HEAD) -eq $head -and (& "$r/tools/heartbeat.ps1" -Root $r -Now $morning -Plan).due -ne 'daily')
} finally { $env:FAKE_MODE = ''; Remove-Item -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue }

# 6. Paths with spaces and Chinese, a rename, and a codex-style plain log that echoes the prompt template.
$r = New-Repo
try {
    $env:FAKE_MODE = 'chinese'
    $c = Tick $r $early
    $env:FAKE_MODE = ''
    $files = @(git -C $r -c core.quotepath=false show --no-renames --name-only --format= HEAD)
    $zh = 'notes ' + (-join [char[]] @(0x7B14, 0x8BB0)) + '.txt'
    $s = State $r '2026-11-30'
    $job = $s.jobs.Values | Where-Object kind -eq 'inbox'
    Check 'Chinese/space path and both sides of a rename are committed' ($c -eq 0 -and ($files -contains $zh) -and ($files -contains 'NEXT-renamed.md') -and ($files -contains 'NEXT.md') -and !(git -C $r status --porcelain))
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

Check 'heartbeat.ps1 parses' ($null -eq (& { $e = $null; [void][Management.Automation.Language.Parser]::ParseFile("$src/heartbeat.ps1", [ref]$null, [ref]$e); if ($e.Count) { $e } }))
if ($script:failures) { throw "$script:failures of $script:total checks failed" }
"all $script:total checks passed"
