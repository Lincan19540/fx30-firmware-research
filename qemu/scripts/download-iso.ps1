# download-iso.ps1 - segmented, resumable download of the Windows 10 22H2 ISO.
# ASCII only on purpose: Windows PowerShell 5.1 reads this file as ANSI and
# non-ASCII comments break parsing.
# Usage: & .\download-iso.ps1 -Url '<link>' -Out '<iso path>'
param(
    [Parameter(Mandatory = $true)][string]$Url,
    [Parameter(Mandatory = $true)][string]$Out,
    [long]$Total = 6096424960,
    [int]$ChunkMB = 16,
    [int]$Workers = 6,
    [int]$Retries = 4,
    [int]$TimeoutSec = 900
)

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$chunk = [long]$ChunkMB * 1MB
$n = [int][Math]::Ceiling($Total / $chunk)
$dir = "$Out.parts"
New-Item -ItemType Directory -Force -Path $dir | Out-Null

$worker = {
    param($url, $total, $chunk, $dir, $id, $workers, $retries, $timeoutSec)
    $n = [int][Math]::Ceiling($total / $chunk)
    for ($i = $id; $i -lt $n; $i += $workers) {
        $start = [long]$i * $chunk
        $end = [Math]::Min($start + $chunk - 1, $total - 1)
        $want = $end - $start + 1
        $p = Join-Path $dir ('{0:d5}.part' -f $i)
        if ((Test-Path $p) -and ((Get-Item $p).Length -eq $want)) { continue }
        for ($try = 1; $try -le $retries; $try++) {
            try {
                $req = [System.Net.HttpWebRequest]::Create($url)
                $req.UserAgent = 'Mozilla/5.0'
                $req.Timeout = $timeoutSec * 1000
                $req.ReadWriteTimeout = $timeoutSec * 1000
                $req.AddRange($start, $end)
                $resp = $req.GetResponse()
                if ($resp.StatusCode -ne [System.Net.HttpStatusCode]::PartialContent) {
                    $resp.Close(); throw "status $($resp.StatusCode)"
                }
                $in = $resp.GetResponseStream()
                $fs = [System.IO.File]::Create($p)
                $buf = New-Object byte[] 262144
                $done = 0
                while (($r = $in.Read($buf, 0, $buf.Length)) -gt 0) { $fs.Write($buf, 0, $r); $done += $r }
                $fs.Close(); $in.Close(); $resp.Close()
                if ($done -ne $want) { throw "short read $done/$want" }
                break
            } catch {
                if (Test-Path $p) { Remove-Item $p -Force -ErrorAction SilentlyContinue }
                if ($try -eq $retries) { throw "chunk $i failed: $($_.Exception.Message)" }
                Start-Sleep -Seconds 3
            }
        }
    }
}

$sw = [Diagnostics.Stopwatch]::StartNew()
$tasks = @()
for ($k = 0; $k -lt $Workers; $k++) {
    $ps = [PowerShell]::Create()
    $null = $ps.AddScript($worker).AddArgument($Url).AddArgument($Total).AddArgument($chunk).AddArgument($dir).AddArgument($k).AddArgument($Workers).AddArgument($Retries).AddArgument($TimeoutSec)
    $tasks += @{ ps = $ps; ar = $ps.BeginInvoke() }
}
foreach ($t in $tasks) {
    try { $null = $t.ps.EndInvoke($t.ar) } catch { "worker error: $($_.Exception.Message)" } finally { $t.ps.Dispose() }
}

$parts = Get-ChildItem $dir -Filter *.part
$got = ($parts | Measure-Object -Property Length -Sum).Sum
"chunks on disk: $($parts.Count)/$n   bytes: $got/$Total"

if ($got -ne $Total) { "INCOMPLETE - rerun this script to resume from the parts already on disk"; exit 1 }

"assembling..."
$outFs = [System.IO.File]::Create($Out)
for ($i = 0; $i -lt $n; $i++) {
    $p = Join-Path $dir ('{0:d5}.part' -f $i)
    $bytes = [System.IO.File]::ReadAllBytes($p)
    $outFs.Write($bytes, 0, $bytes.Length)
    Remove-Item $p -Force
}
$outFs.Close()
Remove-Item $dir -Recurse -Force
$f = Get-Item $Out
"done: $($f.Length) bytes ($([math]::Round($f.Length/1GB,2)) GB) in $([math]::Round($sw.Elapsed.TotalMinutes,1)) min"
