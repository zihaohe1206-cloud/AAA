# Run TASK.md once on Gemini 4 Neon at a given effort, then score with hidden-test.mjs.
# Usage: pwsh experiments/agy-neon-effort/run.ps1 -Effort low -Rep 1
param([Parameter(Mandatory)][ValidateSet('low','medium','high','xhigh')] [string] $Effort, [int] $Rep = 1, [ValidateSet(1,2)] [int] $Task = 1, [string] $Root = "$env:TEMP\agy-neon-effort")
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$sfx = if ($Task -eq 1) { '' } else { "$Task" }
$file = if ($Task -eq 1) { 'canon.mjs' } else { 'sheet.mjs' }
$dir = Join-Path $Root "t$Task-$Effort-$Rep"
if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
New-Item -ItemType Directory -Force $dir | Out-Null
function Get-GeminiQuota { (& agy -p '/quota' 2>$null | Where-Object { $_ -match '^Gemini Models\tFive Hour' }) -replace '.*\t(\d+)%.*', '$1' }
$q0 = Get-GeminiQuota
$prompt = Get-Content -Raw (Join-Path $here "TASK$sfx.md")
$sw = [Diagnostics.Stopwatch]::StartNew()
Push-Location $dir
try { $out = & agy -p $prompt --model "gemini-4-neon-$Effort" --sandbox --output-format json 2>&1 | Out-String } finally { Pop-Location }
$sw.Stop()
$out | Set-Content (Join-Path $dir 'agent.json')
$q1 = Get-GeminiQuota
$usage = try { ($out | ConvertFrom-Json).usage } catch { $null }
$score = if (Test-Path (Join-Path $dir $file)) { node (Join-Path $here "hidden-test$sfx.mjs") (Join-Path $dir $file) | ConvertFrom-Json } else { [pscustomobject]@{ pass = 0; total = 0; fails = @("no $file") } }
$row = [pscustomobject]@{ task = $Task; effort = $Effort; rep = $Rep; outTokens = $usage.output_tokens; thinkTokens = $usage.thinking_tokens; seconds = [math]::Round($sw.Elapsed.TotalSeconds); quota5hBefore = $q0; quota5hAfter = $q1; pass = $score.pass; total = $score.total; fails = ($score.fails | ConvertTo-Json -Compress -Depth 4) }
$row | ConvertTo-Json -Compress | Add-Content (Join-Path $here 'results.jsonl')
$row
