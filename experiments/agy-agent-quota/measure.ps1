# Interleave identical agy -p runs, default agent vs --agent plain; read precise remaining_fraction around each run. Keep ASCII.
param([int]$Pairs = 3, [string]$Model = 'gemini-4-neon-low')
$ws = Join-Path $PSScriptRoot 'ws'; Set-Location $ws
if (!(Test-Path doc.md)) { Copy-Item (Join-Path $PSScriptRoot "../../METHOD.md") doc.md }   # sample input (2026-11-29 run used METHOD.md, 14 KB)
$prompt = 'Read doc.md in the current directory. Then list its section headings and give a three-sentence summary of each section. Do not edit any file.'
function Get-Q { $j = (agy -p '/usage' --output-format json 2>$null | Out-String) | ConvertFrom-Json
  $b = ($j.command.data.groups | Where-Object name -eq 'Gemini Models').buckets
  [pscustomobject]@{ week = ($b | Where-Object window -eq 'weekly').remaining_fraction; h5 = ($b | Where-Object window -eq '5h').remaining_fraction } }
$out = Join-Path $PSScriptRoot 'measure.jsonl'
for ($k = 1; $k -le $Pairs; $k++) {
  $order = if ($k % 2) { 'default', 'plain' } else { 'plain', 'default' }
  foreach ($cond in $order) {
    $q0 = Get-Q
    $a = @('-p', $prompt, '--model', $Model, '--output-format', 'json'); if ($cond -eq 'plain') { $a += @('--agent', 'plain') }
    $j = (& agy @a 2>$null | Out-String) | ConvertFrom-Json
    Start-Sleep 15; $q1 = Get-Q
    [ordered]@{ pair = $k; cond = $cond; status = $j.status; turns = $j.num_turns; input = $j.usage.input_tokens; output = $j.usage.output_tokens; thinking = $j.usage.thinking_tokens; cache = $j.usage.cache_read_tokens;
      week_pp = [math]::Round(($q0.week - $q1.week) * 100, 4); h5_pp = [math]::Round(($q0.h5 - $q1.h5) * 100, 4) } | ConvertTo-Json -Compress | Add-Content $out
  }
}
