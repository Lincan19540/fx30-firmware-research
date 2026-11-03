# watch-camera-reboot.ps1 - log USB appear/disappear timestamps for Sony devices.
# ASCII only (Windows PowerShell 5.1 reads this file as ANSI).
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\watch-camera-reboot.ps1 -Minutes 5
#
# Writes a timestamped log next to this script. A regular cycle (device appears,
# disappears, reappears at a stable interval) is evidence of a boot loop rather
# than a one-off glitch.

param(
    [int]$Minutes = 5,
    [string]$VendorId = '054C',
    [string]$LogPath = ''
)

$ErrorActionPreference = 'Continue'
if (-not $LogPath) {
    $LogPath = Join-Path $PSScriptRoot ('camera-usb-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log')
}

function Now { (Get-Date).ToString('yyyy-MM-dd HH:mm:ss.fff') }
function Log($line) { $line | Tee-Object -FilePath $LogPath -Append | Out-Null }
function Say($line, $color = 'Gray') { Write-Host $line -ForegroundColor $color; Log $line }

function Snapshot {
    $set = @{}
    Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceId -match "VID_$VendorId" } |
        ForEach-Object { $set[$_.InstanceId] = $_.Status }
    return $set
}

Say "=== camera USB reboot watch ===" 'Cyan'
Say ("host    : {0}" -f $env:COMPUTERNAME)
Say ("log     : {0}" -f $LogPath)
Say ("window  : {0} minutes, poll 500 ms" -f $Minutes)
Say ""

$prev = Snapshot
Say ("[{0}] initial state: {1} Sony instance(s)" -f (Now), $prev.Count)
foreach ($k in $prev.Keys) { Say ("          {0}  status={1}" -f $k, $prev[$k]) }
Say ""

$appear = 0
$gone = 0
$appearTimes = New-Object System.Collections.Generic.List[datetime]
$deadline = (Get-Date).AddMinutes($Minutes)

while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 500
    $cur = Snapshot

    foreach ($k in $cur.Keys) {
        if (-not $prev.ContainsKey($k)) {
            $appear++
            $appearTimes.Add((Get-Date))
            Say ("[{0}] APPEAR  {1}  status={2}" -f (Now), $k, $cur[$k]) 'Green'
        }
    }
    foreach ($k in $prev.Keys) {
        if (-not $cur.ContainsKey($k)) {
            $gone++
            Say ("[{0}] GONE    {1}" -f (Now), $k) 'Yellow'
        }
    }
    $prev = $cur
}

Say ""
Say "=== summary ===" 'Cyan'
Say ("appear events: {0}" -f $appear)
Say ("gone   events: {0}" -f $gone)

if ($appearTimes.Count -ge 2) {
    $gaps = @()
    for ($i = 1; $i -lt $appearTimes.Count; $i++) {
        $gaps += [math]::Round(($appearTimes[$i] - $appearTimes[$i - 1]).TotalSeconds, 1)
    }
    Say ("reappear intervals (s): {0}" -f ($gaps -join ', '))
    $avg = ($gaps | Measure-Object -Average).Average
    Say ("average interval: {0:N1}s" -f $avg)
    Say "VERDICT: regular re-enumeration => the camera is boot-looping (power/board/firmware)."
} elseif ($appear -eq 0 -and $gone -eq 0) {
    Say "VERDICT: no USB change in the window. Either the camera is stable (not looping) or it is off."
} else {
    Say "VERDICT: a single change was seen. Re-run for a longer window to judge whether it repeats."
}
