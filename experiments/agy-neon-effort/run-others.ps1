# Same TASK2 on Codex (gpt-6.2-sol) or headless Claude, for quota-per-task comparison with Neon.
# Usage: pwsh experiments/agy-neon-effort/run-others.ps1 -Agent codex -Effort medium
#        pwsh experiments/agy-neon-effort/run-others.ps1 -Agent claude -Effort medium   (Claude quota: read the session usage tool before/after)
param([Parameter(Mandatory)][ValidateSet('codex','claude')] [string] $Agent, [Parameter(Mandatory)] [string] $Effort, [int] $Rep = 1, [string] $Root = "$env:TEMP\agy-neon-effort")
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; $repo = Resolve-Path "$here\..\.."
$dir = Join-Path $Root "t2-$Agent-$Effort-$Rep"
if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
New-Item -ItemType Directory -Force $dir | Out-Null
$prompt = Get-Content -Raw (Join-Path $here 'TASK2.md')
function Get-Codex5h { ((& pwsh -NoProfile -File "$repo\tools\codex-quota.ps1" | Out-String) -split "`n" | Where-Object { $_ -match '^5h\s' }) -replace '^5h\s+(\d+).*', '$1' }
$q0 = if ($Agent -eq 'codex') { Get-Codex5h } else { '' }
$sw = [Diagnostics.Stopwatch]::StartNew()
if ($Agent -eq 'codex') {
    $exe = (Get-ChildItem "$env:LOCALAPPDATA\OpenAI\Codex\bin\*\codex.exe" | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
    $prompt | & $exe exec -m gpt-6.2-sol -c "model_reasoning_effort=`"$Effort`"" -s workspace-write --skip-git-repo-check --json -C $dir - 2>$null | Set-Content (Join-Path $dir 'agent.jsonl')
    $last = Get-Content (Join-Path $dir 'agent.jsonl') | Where-Object { $_ -match 'output_tokens' } | Select-Object -Last 1
    $outTok = if ($last -match '"output_tokens":(\d+)') { [int]$Matches[1] } else { $null }
    $thinkTok = if ($last -match '"reasoning_output_tokens":(\d+)') { [int]$Matches[1] } else { $null }
} else {
    Push-Location $dir
    try { $json = $prompt | & "$HOME\.local\bin\claude.exe" -p --model claude-opus-5-5 --effort $Effort --output-format json --permission-mode acceptEdits --allowedTools 'Read,Write,Edit,Glob,Grep,PowerShell(node *),Bash(node *)' 2>$null | Out-String } finally { Pop-Location }
    $json | Set-Content (Join-Path $dir 'agent.json')
    $u = ($json | ConvertFrom-Json).usage
    $outTok = $u.output_tokens; $thinkTok = $null
}
$sw.Stop()
$q1 = if ($Agent -eq 'codex') { Get-Codex5h } else { '' }
$f = Join-Path $dir 'sheet.mjs'
$score = if (Test-Path $f) { node (Join-Path $here 'hidden-test2.mjs') $f | ConvertFrom-Json } else { [pscustomobject]@{ pass = 0; total = 0; fails = @('no sheet.mjs') } }
$row = [pscustomobject]@{ task = 2; agent = $Agent; effort = $Effort; rep = $Rep; seconds = [math]::Round($sw.Elapsed.TotalSeconds); outTokens = $outTok; thinkTokens = $thinkTok; quota5hBefore = $q0; quota5hAfter = $q1; pass = $score.pass; total = $score.total; fails = ($score.fails | ConvertTo-Json -Compress -Depth 4) }
$row | ConvertTo-Json -Compress | Add-Content (Join-Path $here 'results-others.jsonl')
$row
