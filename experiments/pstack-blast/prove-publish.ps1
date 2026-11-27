$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -ne 5 -or $PSVersionTable.PSVersion.Minor -ne 1) {
    throw 'Run this proof with Windows PowerShell 5.1.'
}

function Assert-Bytes($Path, $Expected) {
    $actual = [Convert]::ToBase64String([IO.File]::ReadAllBytes($Path))
    if ($actual -cne $Expected) { throw "Unexpected bytes at $Path" }
}

$lab = [IO.Directory]::CreateDirectory((Join-Path $PSScriptRoot ('proof-' + [guid]::NewGuid().ToString('N')))).FullName
$oldTemp = $env:TEMP
$oldTmp = $env:TMP
try {
    $zip = Join-Path $lab 'commit.zip'
    git -C (Join-Path $PSScriptRoot '../..') archive --format=zip --output=$zip 07eab08 tools/publish-report.ps1 tools/test-report-dates.ps1 reports/2026-11-24.html
    if ($LASTEXITCODE -ne 0) { throw 'Could not extract commit 07eab08.' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($zip, $lab)
    $reports = Join-Path $lab 'reports'
    $desktop = [IO.Directory]::CreateDirectory((Join-Path $lab 'desktop')).FullName
    $publisher = Join-Path $lab 'tools/publish-report.ps1'
    $latest = Join-Path $desktop ([regex]::Unescape('AI \u6280\u672F\u65E5\u62A5.html'))
    $priorDate = '2026-11-23'
    $date = '2026-11-24'
    $source = Join-Path $reports "$date.html"
    $datedArchive = Join-Path $reports "$priorDate.html"
    $newBytes = [Convert]::ToBase64String([IO.File]::ReadAllBytes($source))
    $prior = '<meta name="aaa-daily-report" content="2026-11-23">desktop edition'
    $priorData = [Text.Encoding]::UTF8.GetBytes($prior)
    $priorBytes = [Convert]::ToBase64String($priorData)
    $sha = [Security.Cryptography.SHA256Managed]::new()
    try { $hash = [BitConverter]::ToString($sha.ComputeHash($priorData)).Replace('-', '') }
    finally { $sha.Dispose() }
    $alternate = Join-Path $reports ("$priorDate-" + [regex]::Unescape('\u684C\u9762\u7559\u5B58') + "-$hash.html")

    [IO.File]::WriteAllBytes($latest, $priorData)
    $null = & $publisher -Date $date -DesktopPath $desktop
    Assert-Bytes $datedArchive $priorBytes
    Assert-Bytes $latest $newBytes
    Write-Output 'PASS missing archive: old bytes archived, new bytes on desktop'

    $projectData = [Text.Encoding]::UTF8.GetBytes('different project edition')
    $projectBytes = [Convert]::ToBase64String($projectData)
    [IO.File]::WriteAllBytes($datedArchive, $projectData)
    [IO.File]::WriteAllBytes($latest, $priorData)
    $null = & $publisher -Date $date -DesktopPath $desktop
    Assert-Bytes $datedArchive $projectBytes
    Assert-Bytes $alternate $priorBytes
    Assert-Bytes $latest $newBytes
    Write-Output 'PASS archive collision: hash-suffixed copy is exact, dated copy preserved'

    [IO.File]::WriteAllBytes($latest, $priorData)
    [IO.File]::WriteAllBytes($alternate, $projectData)
    $reason = ''
    try { $null = & $publisher -Date $date -DesktopPath $desktop }
    catch { $reason = $_.Exception.Message }
    if ($reason -cne 'Archive verification failed.') { throw "Unexpected refusal: $reason" }
    Assert-Bytes $latest $priorBytes
    Assert-Bytes $alternate $projectBytes
    Write-Output 'PASS corrupt archive: replacement refused and old desktop bytes preserved'

    [IO.File]::WriteAllBytes($alternate, $priorData)
    $reader = [IO.File]::Open($latest, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    try {
        $replaceFailure = $null
        try { $null = & $publisher -Date $date -DesktopPath $desktop }
        catch { $replaceFailure = $_.Exception }
        if ($replaceFailure.InnerException -isnot [IO.IOException] -or
            ($replaceFailure.InnerException.HResult -band 0xFFFF) -ne 32) {
            throw "Expected a sharing violation from replacement: $replaceFailure"
        }
        Assert-Bytes $latest $priorBytes
        Assert-Bytes $alternate $priorBytes
    } finally { $reader.Dispose() }
    $null = & $publisher -Date $date -DesktopPath $desktop
    Assert-Bytes $latest $newBytes
    Write-Output 'PASS desktop lock: sharing violation preserves both copies, retry publishes'

    $env:TEMP = $lab
    $env:TMP = $lab
    $cases = @(& (Join-Path $lab 'tools/test-report-dates.ps1'))
    if ($cases.Count -ne 4 -or @($cases | Where-Object { !$_.Passed }).Count -ne 0) {
        throw 'Committed date tests did not all pass.'
    }
    Write-Output 'PASS committed date suite: valid publishes, three stale fixtures refused'
} finally {
    $env:TEMP = $oldTemp
    $env:TMP = $oldTmp
    $proofRoot = [IO.Path]::GetFullPath($PSScriptRoot) + [IO.Path]::DirectorySeparatorChar
    $resolvedLab = (Resolve-Path -LiteralPath $lab).ProviderPath
    if (!$resolvedLab.StartsWith($proofRoot, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Unexpected scratch directory: $resolvedLab"
    }
    Remove-Item -LiteralPath $resolvedLab -Recurse -Force
}
