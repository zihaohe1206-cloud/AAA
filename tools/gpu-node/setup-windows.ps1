# One-time setup that turns the Windows checkout into a GPU node (2026-12-09). Keep ASCII; runs on 5.1 and 7.
# Run it ON WINDOWS from the repo root, in an administrator PowerShell (the firewall step needs it):
#   git pull
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gpu-node\setup-windows.ps1          # preview only
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gpu-node\setup-windows.ps1 -Apply   # do it
# Why a script the user runs: agents on the Mac may read Windows over SSH but not change it (auto-mode review).
# What it does (each step is skipped when already done, so it is safe to run again):
#   1. Disable the "AAA heartbeat" scheduled task (not deleted) and end stuck heartbeat processes: the Mac runs the
#      project now; Windows only serves models.
#   2. Save local git changes to a patch under %LOCALAPPDATA%\AAA-gpu\, discard them, git pull --ff-only.
#      Refuses when there are unpushed commits.
#   3. Sparse checkout: keep only the folders the GPU node uses (list in $Keep). Other tracked files leave the
#      working tree but stay in git; undo with:  git sparse-checkout disable
#      Ignored data (models, venvs, outputs) is never deleted by this script.
#   4. Firewall rule: Strata port only from Tailscale (100.64.0.0/10).
#   6. -PruneData (2026-12-09, user said delete): move the experiment outputs that were copied to the Mac (verified
#      byte for byte: 1150 files, 5141717932 bytes) to the Recycle Bin. Kept: training datasets (lora/dataset), the
#      LoRA training and whisper environments, everything tracked. Refuses unless the set is exactly the one copied
#      minus the datasets ($PruneFiles / $PruneBytes), so nothing created since can be lost.
#   5. Install Strata (official install.ps1, pinned release, SHA256 checked), print the model plan, download the model
#      and serve it on the Tailscale address with an API key, saved as preset "aaa" for tools/gpu.ps1 llm-start.
# Record: experiments/gpu-node/RESULT.md

param(
    [switch] $Apply,
    [string] $Model = 'iq3_xxs',
    [int] $LlmPort = 8080,
    [switch] $SkipStrata,
    [switch] $SkipModel,
    [switch] $PruneData
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Keep = @('tools/image', 'tools/gpu-node', 'tools/video', 'experiments/krea2', 'experiments/anime')
$StrataRelease = 'https://github.com/Niko1221/Strata/releases/download/v0.2.29'
$StrataInstallSha = '231b6323ecd99b42ac645056a9c5d162b2e1610ad6d4a8956b24de996c86dde9'
$strata = Join-Path $env:LOCALAPPDATA 'Strata\terminal\current\bin\strata.cmd'
$backupDir = Join-Path $env:LOCALAPPDATA 'AAA-gpu'
$PruneFiles = 1060; $PruneBytes = 5077210261
$PruneSkip = '\.uv-cache|/\.python|\.venv|/musubi-tuner/|/sd-scripts/|/\.tmp/|__pycache__|/lora/dataset/'

function Say([string] $m) { Write-Host $m }
function Git-Read {
    # Read-only git query. Windows PowerShell 5.1 turns native stderr into a terminating error under
    # ErrorActionPreference=Stop (e.g. "this worktree is not sparse"), so run it under Continue and drop stderr.
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $out = & git @args 2>$null } finally { $ErrorActionPreference = $old }
    return $out
}
function Do-Step([string] $what, [scriptblock] $action) {
    if ($Apply) { Say "[do]   $what"; & $action } else { Say "[plan] $what" }
}
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
Say "repo: $repo   apply: $Apply   admin: $isAdmin"
Set-Location $repo

# 1. Heartbeat off
$task = Get-ScheduledTask -TaskName 'AAA heartbeat' -ErrorAction SilentlyContinue
if ($task -and $task.State -ne 'Disabled') { Do-Step 'disable scheduled task "AAA heartbeat"' { Disable-ScheduledTask -TaskName 'AAA heartbeat' | Out-Null } }
else { Say '[ok]   heartbeat task already disabled or absent' }
$hb = @(Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*heartbeat.ps1*' -and $_.ProcessId -ne $PID })
foreach ($p in $hb) { Do-Step "end heartbeat process $($p.ProcessId) (started $($p.CreationDate))" { Stop-Process -Id $p.ProcessId -Force } }

# 2. Git: back up local changes, discard, pull
$ahead = (Git-Read rev-list --count '@{u}..HEAD')
if ($ahead -and [int]$ahead -gt 0) { throw "$ahead unpushed commit(s): push them first, nothing changed" }
$dirty = @(Git-Read status --porcelain)
if ($dirty.Count -gt 0) {
    Do-Step "save $($dirty.Count) local change(s) to a patch in $backupDir, then discard them" {
        New-Item -ItemType Directory -Force $backupDir | Out-Null
        $stamp = Get-Date -Format 'yyyyMMdd-HHmm'
        Git-Read status --porcelain | Set-Content (Join-Path $backupDir "status-$stamp.txt") -Encoding utf8
        Git-Read diff --binary | Set-Content (Join-Path $backupDir "changes-$stamp.patch") -Encoding utf8
        $null = Git-Read checkout -- .
    }
} else { Say '[ok]   no local changes' }
Do-Step 'git pull --ff-only' { $null = Git-Read pull --ff-only; if ($LASTEXITCODE -ne 0) { throw 'git pull failed' } }

# 3. Sparse checkout
$cur = @(if ((Git-Read config --get core.sparseCheckout) -eq 'true') { Git-Read sparse-checkout list })
if (($cur -join ',') -ne ($Keep -join ',')) {
    Do-Step "sparse checkout, keep: $($Keep -join ', ') (plus files at the root and directly in their parents)" {
        $null = Git-Read sparse-checkout set --cone @Keep
        if ($LASTEXITCODE -ne 0) { throw 'git sparse-checkout failed' }
    }
} else { Say '[ok]   sparse checkout already set' }

# 4. Firewall
$rule = Get-NetFirewallRule -Name 'strata-tailscale' -ErrorAction SilentlyContinue
if (!$rule) {
    if (!$isAdmin -and $Apply) { throw 'the firewall step needs an administrator PowerShell' }
    Do-Step "firewall: TCP $LlmPort inbound only from 100.64.0.0/10" {
        New-NetFirewallRule -Name 'strata-tailscale' -DisplayName "Strata $LlmPort (Tailscale only)" -Direction Inbound `
            -Protocol TCP -LocalPort $LlmPort -RemoteAddress 100.64.0.0/10 -Action Allow | Out-Null
    }
} else { Say '[ok]   firewall rule strata-tailscale exists' }

# 6. Prune experiment data already copied to the Mac (only with -PruneData)
if ($PruneData) {
    $tracked = @{}; Git-Read ls-files -- experiments/krea2 experiments/anime | ForEach-Object { $tracked[$_] = 1 }
    $victims = @(Get-ChildItem experiments\krea2, experiments\anime -Recurse -File -Force | Where-Object {
        $rel = $_.FullName.Substring($repo.Length + 1).Replace('\', '/')
        $rel -notmatch $PruneSkip -and -not $tracked.ContainsKey($rel) })
    $bytes = ($victims | Measure-Object Length -Sum).Sum
    Say "[info] prune set: $($victims.Count) files, $bytes bytes (expected $PruneFiles, $PruneBytes)"
    if ($victims.Count -eq 0) { Say '[ok]   nothing left to prune' }
    elseif ($victims.Count -ne $PruneFiles -or $bytes -ne $PruneBytes) {
        throw 'prune set differs from what was copied to the Mac; nothing deleted. Ask the Mac agent to copy again.'
    } else {
        Do-Step "move $($victims.Count) files ($([math]::Round($bytes/1GB,2)) GB) to the Recycle Bin" {
            Add-Type -AssemblyName Microsoft.VisualBasic
            foreach ($f in $victims) {
                [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($f.FullName, 'OnlyErrorDialogs', 'SendToRecycleBin')
            }
            # drop folders the move left empty (deepest first)
            Get-ChildItem experiments\krea2, experiments\anime -Recurse -Directory -Force |
                Sort-Object { $_.FullName.Length } -Descending |
                Where-Object { $_.FullName.Replace('\', '/') -notmatch $PruneSkip -and -not (Get-ChildItem $_.FullName -Force) } |
                ForEach-Object { Remove-Item $_.FullName -Force }
        }
    }
}

# 5. Strata. Native tools print progress on stderr, which 5.1 would turn into terminating errors under Stop;
# from here on cmdlets that must stop say -ErrorAction Stop and native exit codes are checked by hand.
$ErrorActionPreference = 'Continue'
if ($SkipStrata) { Say '[skip] Strata'; return }
if (!(Test-Path $strata)) {
    Do-Step "install Strata from $StrataRelease (install.ps1, SHA256 checked; no admin, adds itself to the user PATH)" {
        $tmp = Join-Path ([IO.Path]::GetTempPath()) 'strata-install.ps1'
        Invoke-WebRequest -UseBasicParsing -TimeoutSec 120 "$StrataRelease/install.ps1" -OutFile $tmp -ErrorAction Stop
        $sha = (Get-FileHash $tmp -Algorithm SHA256 -ErrorAction Stop).Hash.ToLower()
        if ($sha -ne $StrataInstallSha) { throw "install.ps1 SHA256 mismatch: $sha" }
        $env:STRATA_FEED = $StrataRelease
        & powershell -NoProfile -ExecutionPolicy Bypass -File $tmp
        if (!(Test-Path $strata)) { throw "Strata did not install to $strata" }
    }
} else { Say "[ok]   Strata installed: $strata" }
if (Test-Path $strata) {
    Say "--- model plan (downloads nothing) ---"
    & $strata launch --plan --family qwen --model $Model --access tailscale --port $LlmPort
}
if ($SkipModel) { Say '[skip] model download and launch'; return }
# ComfyUI and Strata do not fit in 16 GB of VRAM together.
$comfy = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*ComfyUI*main.py*' })
foreach ($p in $comfy) { Do-Step "stop ComfyUI $($p.ProcessId) to free the GPU" { Stop-Process -Id $p.ProcessId -Force } }
Do-Step "download and serve Qwen3.8-Flash-Next $Model on Tailscale port $LlmPort with an API key (preset aaa; long download)" {
    & $strata launch --family qwen --model $Model --access tailscale --port $LlmPort --save-preset aaa --yes --no-tui
    if ($LASTEXITCODE -ne 0) { throw "strata launch exited $LASTEXITCODE" }
    & $strata launch --status
}
if (!$Apply) { Say ''; Say 'Preview only. Run again with -Apply to do it.' }
