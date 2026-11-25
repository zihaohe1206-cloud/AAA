# Every agent starts here. Works from Windows PowerShell 5.1 and PowerShell 7 (keep this file ASCII).
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/start.ps1
# Checks the shared PowerShell 7, then exposes .agents/skills to Claude through junctions.
[CmdletBinding()]
param([string] $ProjectRoot)

$ErrorActionPreference = 'Stop'
if (!$ProjectRoot) { $ProjectRoot = Split-Path $PSScriptRoot -Parent }   # 5.1 -File leaves it empty in param()

# AAA_PWSH names an explicit runner; otherwise PATH. Agent-private runtimes are never searched.
$name = if ($env:AAA_PWSH) { $env:AAA_PWSH } else { 'pwsh' }
$command = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (!$command) {
    throw "PowerShell 7 not found ('$name'). Install: winget install --id Microsoft.PowerShell -e --source winget"
}
$version = & $command.Source -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'
if ($LASTEXITCODE -or [int]("$version".Split('.')[0]) -lt 7) {
    throw "PowerShell 7 required, found '$version' at $($command.Source)"
}

$sourceRoot = [IO.Path]::GetFullPath((Join-Path $ProjectRoot '.agents\skills'))
$linkRoot = [IO.Path]::GetFullPath((Join-Path $ProjectRoot '.claude\skills'))
$problems = @()
$linked = 0

# Drop only junctions we own (they point directly into sourceRoot) whose skill is gone.
if (Test-Path -LiteralPath $linkRoot) {
    foreach ($entry in Get-ChildItem -LiteralPath $linkRoot -Directory -Force) {
        if ($entry.LinkType -ne 'Junction') { continue }
        $target = [IO.Path]::GetFullPath([string](@($entry.Target)[0])).TrimEnd('\')
        if ((Split-Path $target -Parent) -eq $sourceRoot -and
            !(Test-Path -LiteralPath (Join-Path $target 'SKILL.md'))) {
            [IO.Directory]::Delete($entry.FullName)   # removes the link, never its target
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
            try { $null = New-Item -ItemType Junction -Path $link -Target $skill.FullName }
            catch { if (!(Test-Path -LiteralPath $link)) { throw } }   # a parallel run made it first
            $existing = Get-Item -LiteralPath $link -Force
        }
        if ($existing.LinkType -eq 'Junction' -and
            [IO.Path]::GetFullPath([string](@($existing.Target)[0])).TrimEnd('\') -eq $skill.FullName.TrimEnd('\')) {
            $linked++
        } else {
            $problems += "$link exists and is not a link to $($skill.FullName); left untouched"
        }
    }
}
[pscustomobject]@{ Pwsh = $command.Source; Version = "$version"; LinkedSkills = $linked; Problems = $problems.Count }
if ($problems.Count) { throw ($problems -join "`n") }
