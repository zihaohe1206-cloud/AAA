# Every agent starts here. Works from Windows PowerShell 5.1 and PowerShell 7 (keep this file ASCII).
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/start.ps1
# Checks the shared PowerShell 7, then exposes .agents/skills to Claude through directory links (junctions on Windows, symlinks on macOS).
[CmdletBinding()]
param([string] $ProjectRoot)

$ErrorActionPreference = 'Stop'
if (!$ProjectRoot) { $ProjectRoot = Split-Path $PSScriptRoot -Parent }   # 5.1 -File leaves it empty in param()
. (Join-Path $PSScriptRoot 'platform.ps1')

# AAA_PWSH names an explicit runner; otherwise PATH. Agent-private runtimes are never searched.
$name = if ($env:AAA_PWSH) { $env:AAA_PWSH } else { 'pwsh' }
$command = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (!$command) {
    $how = if ((Get-AaaPlatform) -eq 'mac') { 'brew install --cask powershell' } else { 'winget install --id Microsoft.PowerShell -e --source winget' }
    throw "PowerShell 7 not found ('$name'). Install: $how"
}
$version = & $command.Source -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'
if ($LASTEXITCODE -or [int]("$version".Split('.')[0]) -lt 7) {
    throw "PowerShell 7 required, found '$version' at $($command.Source)"
}

$sourceRoot = [IO.Path]::GetFullPath((Join-Path $ProjectRoot '.agents/skills'))
$linkRoot = [IO.Path]::GetFullPath((Join-Path $ProjectRoot '.claude/skills'))
$problems = @()
$linked = 0

# Drop only links we own (they point directly into sourceRoot) whose skill is gone.
if (Test-Path -LiteralPath $linkRoot) {
    # On macOS a symlink whose skill was renamed away is no longer a directory, so -Directory would skip it forever;
    # list links too there. Windows junctions stay directories, so Windows keeps the -Directory listing (2026-12-02).
    $onWindows = (Get-AaaPlatform) -eq 'windows'
    $entries = if ($onWindows) { Get-ChildItem -LiteralPath $linkRoot -Directory -Force }
               else { Get-ChildItem -LiteralPath $linkRoot -Force | Where-Object { $_.PSIsContainer -or $_.LinkType -eq 'SymbolicLink' } }
    foreach ($entry in $entries) {
        $target = Get-AaaLinkTarget $entry
        if (!$target) { continue }
        if ((Split-Path $target -Parent) -eq $sourceRoot -and
            !(Test-Path -LiteralPath (Join-Path $target 'SKILL.md'))) {
            # removes the link, never its target (a dangling symlink is unlinked like a file on Unix)
            if ($onWindows) { [IO.Directory]::Delete($entry.FullName) } else { [IO.File]::Delete($entry.FullName) }
        }
    }
}

if (Test-Path -LiteralPath $sourceRoot) {
    foreach ($skill in Get-ChildItem -LiteralPath $sourceRoot -Directory) {
        if (!(Test-Path -LiteralPath (Join-Path $skill.FullName 'SKILL.md'))) { continue }
        $link = Join-Path $linkRoot $skill.Name
        $existing = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
        if (!$existing) {
            $null = New-Item -ItemType Directory -Force -Path $linkRoot
            try { New-AaaDirLink $link $skill.FullName }
            catch { if (!(Test-Path -LiteralPath $link)) { throw } }   # a parallel run made it first
            $existing = Get-Item -LiteralPath $link -Force
        }
        if ((Get-AaaLinkTarget $existing) -eq $skill.FullName.TrimEnd('\', '/')) {
            $linked++
        } else {
            $problems += "$link exists and is not a link to $($skill.FullName); left untouched"
        }
    }
}
[pscustomobject]@{ Pwsh = $command.Source; Version = "$version"; LinkedSkills = $linked; Problems = $problems.Count }
if ($problems.Count) { throw ($problems -join "`n") }
