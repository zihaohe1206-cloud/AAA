# Run from any directory. Return objects so agents can filter or export the snapshot.
[CmdletBinding()]
param([string] $Query = '')

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
$codexRoot = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$roots = [ordered]@{
    'project'      = Join-Path $projectRoot '.agents/skills'
    'user-agents'  = Join-Path $HOME '.agents/skills'
    'user-codex'   = Join-Path $codexRoot 'skills'
    'system'       = Join-Path $codexRoot 'skills/.system'
    'plugin-cache' = Join-Path $codexRoot 'plugins/cache'
}

foreach ($scope in $roots.Keys) {
    $root = $roots[$scope]
    if (!(Test-Path -LiteralPath $root -PathType Container)) { continue }
    $pattern = if ($scope -eq 'plugin-cache') { '*/*/*/skills/*/SKILL.md' } else { '*/SKILL.md' }
    foreach ($file in (Get-ChildItem -Path (Join-Path $root $pattern) -File | Sort-Object FullName)) {
        $raw = Get-Content -LiteralPath $file.FullName -Raw -Encoding utf8
        $header = [regex]::Match($raw, '(?ms)^---\r?\n(.*?)^---\s*$').Groups[1].Value
        $name = [regex]::Match($header, '(?m)^name:[ \t]*(.+)$').Groups[1].Value.Trim().Trim('"', "'")
        if (!$name) { $name = $file.Directory.Name }
        $description = [regex]::Match($header, '(?m)^description:[ \t]*([^\r\n]*(?:\r?\n[ \t]+[^\r\n]+)*)').Groups[1].Value.Trim()
        $description = ($description -replace '^[>|][+-]?\s+', '' -replace '\s+', ' ').Trim('"', "'")
        if ("$name $description".IndexOf($Query, [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
        [pscustomobject]@{ Scope = $scope; Name = $name; Description = $description; Path = $file.FullName }
    }
}
