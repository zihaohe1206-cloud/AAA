# Send a local notification (Windows toast, macOS Notification Center) without third-party modules or push services. Keep ASCII (5.1 and 7).
# Usage:
#   pwsh -NoProfile -File tools/notify.ps1 -Title "Done" -Message "Summary" [-Link "C:\path\file.html"] [-DryRun] [-AppId "..."]
# Rationale (2026-11-29 personal-agent build):
#   - Unattended runs need a local notification to the user on completion.
#   - PowerShell 7 cannot load WinRT types directly, so pwsh delegates to Windows PowerShell (powershell.exe).
#   - BurntToast is archived and not used; third-party push services (e.g. ntfy) are avoided to keep content local.

param(
    [string] $Title,
    [string] $Message = '',
    [string] $Link = '',
    [switch] $DryRun,
    [string] $AppId = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe',
    [string] $EncodedPayload = ''
)

$ErrorActionPreference = 'Stop'

if (-not [string]::IsNullOrEmpty($EncodedPayload)) {
    [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
    $json = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($EncodedPayload))
    $payload = $json | ConvertFrom-Json
    $Title = [string] $payload.Title
    $Message = [string] $payload.Message
    $Link = [string] $payload.Link
    $DryRun = [bool] $payload.DryRun
    if (-not [string]::IsNullOrWhiteSpace([string] $payload.AppId)) {
        $AppId = [string] $payload.AppId
    }
}

if ([string]::IsNullOrWhiteSpace($Title)) {
    throw 'Title is required.'
}

. (Join-Path $PSScriptRoot 'platform.ps1')
if ((Get-AaaPlatform) -ne 'windows') {
    # macOS: Notification Center through osascript (built in, no third-party tool). A banner cannot carry a click target,
    # so the link goes into the text. Verified on a real Mac 2026-12-01 (banner shown, no extra permission prompt).
    function ConvertTo-AppleString([string] $s) { '"' + ($s -replace '\\', '\\' -replace '"', '\"' -replace "[`r`n]+", ' ') + '"' }
    $body = if ($Link) { "$Message ($Link)".Trim() } else { $Message }
    $script = "display notification $(ConvertTo-AppleString $body) with title $(ConvertTo-AppleString $Title)"
    if ($DryRun) { Write-Output $script; exit 0 }
    & osascript -e $script
    exit $LASTEXITCODE
}

if ($PSVersionTable.PSVersion.Major -ge 7 -and [string]::IsNullOrEmpty($EncodedPayload)) {
    $payloadObj = @{
        Title   = $Title
        Message = $Message
        Link    = $Link
        DryRun  = [bool] $DryRun
        AppId   = $AppId
    }
    $json = $payloadObj | ConvertTo-Json -Compress
    $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json))

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'powershell.exe'
    $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -EncodedPayload `"$b64`""
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [Text.Encoding]::UTF8

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    $null = $proc.Start()
    $stdout = $proc.StandardOutput.ReadToEnd()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    $exitCode = $proc.ExitCode
    $proc.Dispose()

    if (-not [string]::IsNullOrEmpty($stdout)) {
        Write-Output ($stdout.TrimEnd("`r", "`n"))
    }
    if ($exitCode -ne 0) {
        if (-not [string]::IsNullOrEmpty($stderr)) {
            [Console]::Error.Write($stderr)
        }
        exit $exitCode
    }
    exit 0
}

$escapedTitle = [Security.SecurityElement]::Escape($Title)
$escapedMessage = [Security.SecurityElement]::Escape($Message)

$toastAttrs = ''
if (-not [string]::IsNullOrWhiteSpace($Link)) {
    $launchUri = ([uri] $Link).AbsoluteUri
    $escapedLaunch = [Security.SecurityElement]::Escape($launchUri)
    $toastAttrs = " activationType=`"protocol`" launch=`"$escapedLaunch`""
}

$xml = "<toast$toastAttrs><visual><binding template=`"ToastGeneric`"><text>$escapedTitle</text><text>$escapedMessage</text></binding></visual></toast>"

if ($DryRun) {
    Write-Output $xml
    exit 0
}

$null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
$null = [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]

$doc = New-Object Windows.Data.Xml.Dom.XmlDocument
$doc.LoadXml($xml)
$toast = [Windows.UI.Notifications.ToastNotification]::new($doc)
$notifier = [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($AppId)
$notifier.Show($toast)
