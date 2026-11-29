# Blind-judge one batch with Codex: images attached with -i in batch order, read-only sandbox.
param([int] $Batch, [string] $Effort = 'low')
$here = $PSScriptRoot
$codex = (Get-ChildItem "$env:LOCALAPPDATA/OpenAI/Codex/bin/*/codex.exe" | Sort-Object LastWriteTime | Select-Object -Last 1).FullName
$items = Get-Content (Join-Path $here "batch$Batch.json") -Raw | ConvertFrom-Json
$imgs = $items | ForEach-Object { Join-Path $here "pairs/$($_.id).jpg" }
$list = ($items | ForEach-Object -Begin { $i = 0 } -Process { $i++; "$i. $($_.id): $($_.request)" }) -join "`n"
$prompt = (Get-Content (Join-Path $here 'JUDGE.md') -Raw) + @"

The $($items.Count) attached images are the grids, in this order (do not open any other file):
$list
"@
$out = Join-Path $here "codex-b$Batch-$Effort.json"
$prompt | & $codex exec -m gpt-6.2-sol -c model_reasoning_effort="`"$Effort`"" -s read-only --skip-git-repo-check `
    --output-last-message $out -C $here -i @imgs - *> (Join-Path $here "codex-b$Batch-$Effort.log")
"batch $Batch exit $LASTEXITCODE -> $out"


