# Where did our agents' time go? (method from jurajb.dev/coding-agents-mostly-waiting)
# Codex: ~/.codex/sessions/<date>/*.jsonl -> model time = previous tool output (or turn start) to next tool call /
# final message; tool time = tool call to its output. Claude headless: --output-format json gives duration_ms and
# duration_api_ms (model) per run.
param([string] $Date = (Get-Date -Format 'yyyy/MM/dd'), [string] $ClaudeGlob = '')
$ErrorActionPreference = 'Stop'
$dir = Join-Path $HOME ".codex/sessions/$Date"
$rows = foreach ($f in Get-ChildItem $dir -Filter *.jsonl) {
    $ev = @([IO.File]::ReadAllLines($f.FullName) | ForEach-Object { ConvertFrom-Json $_ -DateKind String })
    $t = { param($e) [DateTimeOffset]::Parse([string]$e.timestamp) }
    $start = & $t $ev[0]; $end = & $t $ev[-1]
    $model = 0.0; $tool = 0.0; $calls = 0; $slow = @{}
    $mark = $start; $pending = @{}
    foreach ($e in $ev) {
        $p = $e.payload.type
        if ($e.type -eq 'response_item' -and $p -in 'custom_tool_call', 'function_call') {
            $now = & $t $e; $model += ($now - $mark).TotalSeconds; $calls++
            $id = if ($e.payload.call_id) { $e.payload.call_id } else { $e.payload.id }
            $cmd = [string]$(if ($e.payload.input) { $e.payload.input } else { $e.payload.arguments })
            $pending[$id] = @($now, ($cmd -replace '\s+', ' ').Substring(0, [math]::Min(70, $cmd.Length)))
        } elseif ($e.type -eq 'response_item' -and $p -in 'custom_tool_call_output', 'function_call_output') {
            $now = & $t $e; $id = $e.payload.call_id
            if ($pending[$id]) { $d = ($now - $pending[$id][0]).TotalSeconds; $tool += $d; $slow[$pending[$id][1]] = $d; $pending.Remove($id) }
            $mark = $now
        } elseif ($e.type -eq 'response_item' -and $p -eq 'message' -and $e.payload.role -eq 'assistant') {
            $now = & $t $e; $model += ($now - $mark).TotalSeconds; $mark = $now
        }
    }
    $total = ($end - $start).TotalSeconds
    $first = ($ev | Where-Object { $_.type -eq 'response_item' -and $_.payload.role -eq 'user' } | Select-Object -First 1).payload.content[0].text
    [pscustomobject]@{
        session = $f.BaseName.Substring(8, 19); total_s = [math]::Round($total); model_s = [math]::Round($model); tool_s = [math]::Round($tool)
        other_s = [math]::Round($total - $model - $tool); calls = $calls
        slowest = (($slow.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1) | ForEach-Object { "{0:N0}s {1}" -f $_.Value, $_.Key })
        task = ([string]$first -replace '\s+', ' ').Substring(0, [math]::Min(50, ([string]$first).Length))
    }
}
$rows
$sum = $rows | Measure-Object total_s, model_s, tool_s -Sum
"CODEX TOTAL {0:N0}s  model {1:N0}s ({2:P0})  tool {3:N0}s ({4:P0})" -f $sum[0].Sum, $sum[1].Sum, ($sum[1].Sum / $sum[0].Sum), $sum[2].Sum, ($sum[2].Sum / $sum[0].Sum)
if ($ClaudeGlob) {
    $c = foreach ($j in Get-ChildItem $ClaudeGlob) {
        try { $o = Get-Content $j.FullName -Raw | ConvertFrom-Json } catch { continue }
        if ($o.duration_ms) { [pscustomobject]@{ file = $j.Name; total_s = [math]::Round($o.duration_ms / 1000); model_s = [math]::Round($o.duration_api_ms / 1000); turns = $o.num_turns; usd = [math]::Round($o.total_cost_usd, 3) } }
    }
    $c
    $cs = $c | Measure-Object total_s, model_s -Sum
    if ($cs[0].Sum) { "CLAUDE TOTAL {0:N0}s  model {1:N0}s ({2:P0})" -f $cs[0].Sum, $cs[1].Sum, ($cs[1].Sum / $cs[0].Sum) }
}
