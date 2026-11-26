param([Parameter(Mandatory=$true)][string]$Url, [Parameter(Mandatory=$true)][string]$Destination)
$ErrorActionPreference='Stop'
$openssl='C:\Program Files\Git\ucrt64\bin\openssl.exe'
$ca='C:\Program Files\Git\ucrt64\etc\ssl\certs\ca-bundle.crt'
$uri=[Uri]$Url
if ($uri.Scheme -ne 'https' -or $uri.Port -ne 443) { throw "Expected an HTTPS URL: $Url" }
$startInfo=New-Object Diagnostics.ProcessStartInfo
$startInfo.FileName=$openssl
$startInfo.Arguments="s_client -quiet -connect $($uri.Host):443 -servername $($uri.Host) -verify_hostname $($uri.Host) -verify_return_error -CAfile " + '"' + $ca + '"'
$startInfo.UseShellExecute=$false
$startInfo.RedirectStandardInput=$true
$startInfo.RedirectStandardOutput=$true
$startInfo.RedirectStandardError=$true
$timer=[Diagnostics.Stopwatch]::StartNew()
$process=[Diagnostics.Process]::Start($startInfo)
$buffer=[IO.MemoryStream]::new()
try {
    $stderr=$process.StandardError.ReadToEndAsync()
    $end=[string][char]13 + [char]10
    $process.StandardInput.Write("GET $($uri.PathAndQuery) HTTP/1.0" + $end + "Host: $($uri.Host)" + $end + 'Connection: close' + $end + $end)
    $process.StandardInput.Close()
    $read=$process.StandardOutput.BaseStream.CopyToAsync($buffer)
    if (!$read.Wait(55000) -or !$process.WaitForExit(2000)) { throw "HTTPS request timed out: $($uri.Host)" }
    if ($process.ExitCode -ne 0) { throw "OpenSSL exit $($process.ExitCode): $($stderr.Result)" }
    $bytes=$buffer.ToArray()
    $headers=[Text.Encoding]::ASCII.GetString($bytes,0,[Math]::Min(32768,$bytes.Length))
    $headerSize=$headers.IndexOf($end+$end)+4
    if ($headerSize -lt 4) { throw "Incomplete response: $($uri.Host)" }
    $headers=$headers.Substring(0,$headerSize)
    $status=$headers.Split([char]10)[0].Trim()
    "$status from $($uri.Host) elapsed=$([Math]::Round($timer.Elapsed.TotalSeconds,3))s"
    if ($status -notmatch '^HTTP/\S+ 200\b') { throw $status }
    $length=$bytes.Length-$headerSize
    if ($headers -notmatch '(?im)^content-length:\s*(\d+)\s*$' -or $length -ne [long]$Matches[1]) { throw 'Missing or mismatched Content-Length' }
    $dest=[IO.File]::Create((Join-Path $PWD $Destination))
    try { $dest.Write($bytes,$headerSize,$length) } finally { $dest.Dispose() }
} finally {
    if (!$process.HasExited) { $process.Kill() }
    $process.Dispose()
    $buffer.Dispose()
}
