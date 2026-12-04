$ErrorActionPreference = 'Stop'
$lab = Join-Path ([IO.Path]::GetTempPath()) ('bench2a-' + [guid]::NewGuid().ToString('N'))
$bin = Join-Path $lab 'bin'
New-Item -ItemType Directory -Force $lab, $bin | Out-Null
$oldPath = $env:PATH
try {
    $mockJs = Join-Path $bin 'mock-agy.mjs'
    Set-Content -LiteralPath $mockJs -Encoding ascii -Value @'
import fs from 'fs';
const idx = process.argv.indexOf('-p');
const prompt = idx >= 0 ? process.argv[idx + 1] : '';
const m = prompt.match(/Input items:\s*(\[[\s\S]*\])$/);
if (!m) process.exit(2);
const items = JSON.parse(m[1]);
const mode = process.env.MOCK_FAULT_MODE || 'size45';
const logFile = process.env.MOCK_CALL_LOG;
if (logFile) fs.appendFileSync(logFile, JSON.stringify({ count: items.length, chars: prompt.length }) + '\n');
if (mode === 'size45' && items.length > 45) {
  process.stderr.write('simulated 120s timeout on >45 items');
  process.exit(1);
}
if (mode === 'size25' && items.length > 25) {
  process.stderr.write('simulated 120s timeout on >25 items');
  process.exit(1);
}
if (mode === 'dead') {
  process.stderr.write('simulated global CLI outage');
  process.exit(1);
}
if (mode === 'poison' && items.some(it => it.id === 'T217' || it.id === 'T274')) {
  console.log(JSON.stringify({ status: 'SUCCESS', response: '[{"id":"T001","track":"tool"' }));
  process.exit(0);
}
const out = items.map(it => ({ id: it.id, track: 'tool', score: 4, entities: [], why: 'ok', suspicious: '' }));
console.log(JSON.stringify({ status: 'SUCCESS', response: JSON.stringify(out) }));
'@
    $shPath = Join-Path $bin 'agy'
    Set-Content -LiteralPath $shPath -Encoding ascii -Value "#!/bin/sh`nexec node `"$mockJs`" `"`$@`"`n"
    & chmod +x $shPath
    $env:PATH = "$bin`:$oldPath"

    $oldTriage = Join-Path $lab 'old-triage-leads.ps1'
    git show 752549b:tools/triage-leads.ps1 | Set-Content -LiteralPath $oldTriage -Encoding utf8
    Copy-Item -LiteralPath 'tools/platform.ps1' -Destination (Join-Path $lab 'platform.ps1')

    foreach ($fault in 'size45', 'size25', 'poison', 'dead') {
        foreach ($ver in 'OLD', 'NEW') {
            $work = Join-Path $lab "$fault-$ver"
            New-Item -ItemType Directory -Force $work | Out-Null
            Copy-Item -LiteralPath 'runs/2026-12-04/merged.json' -Destination (Join-Path $work 'merged.json')
            $callLog = Join-Path $work 'calls.jsonl'
            $env:MOCK_FAULT_MODE = $fault
            $env:MOCK_CALL_LOG = $callLog
            $scriptPath = if ($ver -eq 'OLD') { $oldTriage } else { 'tools/triage-leads.ps1' }
            $null = & $scriptPath -Dir $work -Agent agy -NoQuotaGuard -Top 12 -WarningAction SilentlyContinue
            $doc = Get-Content -Raw (Join-Path $work 'triaged.json') | ConvertFrom-Json
            $calls = @(if (Test-Path $callLog) { Get-Content $callLog }).Count
            $fbTop = @($doc.top | Where-Object { $_.Why -eq 'rule-fallback' }).Count
            $bisected = if ($doc.PSObject.Properties['chunksBisected']) { $doc.chunksBisected } else { 0 }
            $pct = [math]::Round(100.0 * $doc.validCount / [math]::Max(1, $doc.inputCount), 1)
            Write-Output ("Fault={0,-6} Ver={1,-3} mode={2,-13} valid={3}/{4} ({5,5}%) calls={6,-2} bisected={7} fbInTop={8}" -f $fault, $ver, $doc.mode, $doc.validCount, $doc.inputCount, $pct, $calls, $bisected, $fbTop)
        }
    }
} finally {
    $env:PATH = $oldPath
    Remove-Item -LiteralPath $lab -Recurse -Force -ErrorAction SilentlyContinue
}
