# check-camera-usb.ps1 - Is the Sony camera visible to Windows right now?
# ASCII only (Windows PowerShell 5.1 reads this file as ANSI).
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\check-camera-usb.ps1
#   powershell -ExecutionPolicy Bypass -File .\check-camera-usb.ps1 -Watch 60
#
# Sony USB vendor id is 054C. FX30 in PC Remote / mass-storage mode shows up
# under that vendor id; the product id varies by mode.

param(
    [int]$Watch = 0,
    [string]$VendorId = '054C'
)

$ErrorActionPreference = 'Continue'

function Show-Device($d) {
    $name = if ($d.FriendlyName) { $d.FriendlyName } else { '(no name)' }
    $status = if ($d.Status) { $d.Status } else { '?' }
    $present = if ($null -ne $d.Present) { $d.Present } else { '?' }
    $instance = $d.InstanceId
    $class = if ($d.Class) { $d.Class } else { '' }
    $pid_ = ''
    if ($instance -match 'PID_([0-9A-Fa-f]{4})') { $pid_ = $Matches[1].ToUpper() }
    "  PID_{0,-6} status={1,-8} present={2,-5} class={3,-10} {4}" -f $pid_, $status, $present, $class, $name
    "        $instance"
}

function Get-CameraDevices {
    $all = Get-PnpDevice -ErrorAction SilentlyContinue
    $all | Where-Object {
        ($_.InstanceId -match "VID_$VendorId") -or
        ($_.FriendlyName -match 'Sony|ILCE|FX30|FX3|A7C|Camera|Imaging')
    }
}

Write-Host "=== Sony camera USB check ===" -ForegroundColor Cyan
Write-Host ("vendor id filter: VID_{0}" -f $VendorId)
Write-Host ("host: {0}  {1}" -f $env:COMPUTERNAME, (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Write-Host ""

$found = Get-CameraDevices
if ($found) {
    Write-Host ("--- matched {0} device(s) ---" -f @($found).Count) -ForegroundColor Green
    foreach ($d in $found) { Show-Device $d }
} else {
    Write-Host "--- no Sony/camera device is currently enumerated ---" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "--- all USB devices (present only) ---"
$usb = Get-PnpDevice -Class USB -PresentOnly -ErrorAction SilentlyContinue |
    Sort-Object FriendlyName
foreach ($d in $usb) {
    $n = if ($d.FriendlyName) { $d.FriendlyName } else { '(no name)' }
    "  {0,-9} {1}" -f $d.Status, $n
}

if ($Watch -gt 0) {
    Write-Host ""
    Write-Host ("--- watching for {0}s: plug or replug the camera now ---" -f $Watch) -ForegroundColor Cyan
    $known = @{}
    foreach ($d in (Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue)) { $known[$d.InstanceId] = $true }
    $deadline = (Get-Date).AddSeconds($Watch)
    $seen = 0
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 700
        foreach ($d in (Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue)) {
            if (-not $known.ContainsKey($d.InstanceId)) {
                $known[$d.InstanceId] = $true
                $seen++
                Write-Host ("  [{0}] NEW  {1}" -f (Get-Date -Format 'HH:mm:ss'), $d.FriendlyName) -ForegroundColor Green
                Write-Host ("         {0}  status={1}" -f $d.InstanceId, $d.Status)
            }
        }
    }
    if ($seen -eq 0) {
        Write-Host "  no new device appeared during the watch window" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "=== verdict ===" -ForegroundColor Cyan
$sony = Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match "VID_$VendorId" -and $_.Present }
if ($sony) {
    $bad = @($sony | Where-Object { $_.Status -ne 'OK' })
    if ($bad.Count -eq 0) {
        "RESPONDING: {0} Sony device(s) enumerated with status OK." -f @($sony).Count
        "The camera's USB stack is alive: Windows sees it and loaded a driver."
    } else {
        "PARTIAL: {0} Sony device(s) present, {1} not OK." -f @($sony).Count, $bad.Count
        "The camera answers on USB but at least one interface failed to start (driver or mode problem)."
    }
} else {
    "NO_RESPONSE: no device with VID_$VendorId is present."
    "Either the camera is off / in a mode that keeps USB down, the cable is charge-only, or the USB stack did not come back after the crash."
}
