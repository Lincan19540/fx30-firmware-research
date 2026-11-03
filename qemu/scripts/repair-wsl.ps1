# repair-wsl.ps1 - repair the component store from a Windows 10 22H2 ISO and enable
# the optional features WSL needs. Run as Administrator. A reboot is required afterwards.
# ASCII only: Windows PowerShell 5.1 reads this file as ANSI.
#
# Usage:
#   .\repair-wsl.ps1 -Iso D:\Win10_22H2.iso -VerifyOnly   # inspect the image only
#   .\repair-wsl.ps1 -Iso D:\Win10_22H2.iso               # verify + repair + enable
[CmdletBinding()]
param(
    [string]$Iso,
    [switch]$VerifyOnly,
    [string]$LogDir = 'C:\Users\Administrator\Documents\deepseek-harness\default-workspace\staging\logs'
)

$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
function Step($m) { Write-Host "`n=== $m ===" -ForegroundColor Cyan }

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Administrator rights required'
}

if (-not $Iso) {
    $Iso = Get-ChildItem "$env:USERPROFILE\Downloads" -Filter *.iso -File -ErrorAction SilentlyContinue |
        Sort-Object Length -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $Iso -or -not (Test-Path $Iso)) { throw 'ISO not found; pass -Iso <path>' }

Step "Image: $Iso"
$img = Get-Item $Iso
"Size: {0:N0} bytes ({1:N2} GB)" -f $img.Length, ($img.Length / 1GB)
if ($img.Length -ne 6096424960) {
    Write-Warning 'Size differs from the known 22H2 zh-CN x64 ISO (6096424960); check the download.'
}

$mounted = $false
try {
    Step 'Mounting ISO'
    $disk = Get-DiskImage -ImagePath $Iso
    if (-not $disk.Attached) { $disk = Mount-DiskImage -ImagePath $Iso -PassThru }
    $mounted = $true
    $vol = $disk | Get-Volume
    $drive = $vol.DriveLetter
    if (-not $drive) { throw 'ISO mounted without a drive letter' }
    $root = "${drive}:"
    "Drive: $root   Label: $($vol.FileSystemLabel)"
    if ($vol.FileSystemLabel -notmatch 'CCCOMA_X64FRE') {
        Write-Warning 'Volume label is not the expected consumer ISO form (CCCOMA_X64FRE_*); check the source.'
    }

    $wim = Join-Path $root 'sources\install.wim'
    $esd = Join-Path $root 'sources\install.esd'
    if (-not (Test-Path $wim)) {
        if (Test-Path $esd) { throw 'ISO only has install.esd; export it to wim first' }
        throw "No sources\install.wim in the ISO: $root"
    }

    Step 'Editions in the image'
    $images = Get-WindowsImage -ImagePath $wim
    $images | ForEach-Object { "  [{0}] {1}" -f $_.ImageIndex, $_.ImageName }

    # Localized names: match the exact Pro edition, never Pro Education / Pro Workstation.
    # Covers English "Windows 10 Pro" and the Chinese name (Pro edition, U+4E13 U+4E1A U+7248).
    $target = $images | Where-Object {
        $_.ImageName -match '^(Windows 10 Pro|Windows 10 \u4e13\u4e1a\u7248)$'
    } | Select-Object -First 1
    if (-not $target) { throw 'No Windows 10 Pro index found in this ISO' }
    $index = $target.ImageIndex
    $src = "/Source:WIM:$wim`:$index"
    "Selected index: [$index] $($target.ImageName)"

    Step 'Version comparison'
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    "Host:  $($cv.ProductName) $($cv.DisplayVersion) build $($cv.CurrentBuild).$($cv.UBR)"
    "Image: build $($target.SPBuild)   version $($target.Version)"

    if ($VerifyOnly) {
        Step 'Verify-only done'
        'The ISO is usable as a DISM source.'
        return
    }

    Step "DISM /RestoreHealth ($src /LimitAccess)"
    $rh = Join-Path $LogDir 'restorehealth.log'
    $p = Start-Process dism.exe -ArgumentList @('/Online', '/Cleanup-Image', '/RestoreHealth', $src, '/LimitAccess', "/LogPath:$rh") -NoNewWindow -Wait -PassThru
    "RestoreHealth exit code: $($p.ExitCode) (0x$('{0:X}' -f $p.ExitCode))"
    if ($p.ExitCode -ne 0) {
        Write-Warning "RestoreHealth failed; see $rh. Still trying to enable features from the image."
    }

    Step 'Enabling Microsoft-Windows-Subsystem-Linux / VirtualMachinePlatform'
    foreach ($f in @('Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform')) {
        $out = & dism.exe /Online /Enable-Feature "/FeatureName:$f" /All $src /LimitAccess /NoRestart 2>&1
        $code = $LASTEXITCODE
        "--- $f => exit $code"
        $out | Select-String -Pattern 'Error|0x' | ForEach-Object { "    $_" }
    }

    Step 'State'
    foreach ($f in @('Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform')) {
        $r = Get-WindowsOptionalFeature -Online -FeatureName $f -ErrorAction SilentlyContinue
        "  $f => " + $(if ($r) { $r.State } else { 'NOT FOUND' })
    }
    "  wsl.exe present: " + (Test-Path C:\Windows\System32\wsl.exe)
    "  reboot pending:  " + (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')

    Step 'Next'
    Write-Host 'If both features are Enabled, reboot and then run wsl-bootstrap.ps1.' -ForegroundColor Yellow
    Write-Host 'If they are still NOT FOUND, the component store cannot be repaired and the OS must be reinstalled.' -ForegroundColor Yellow
}
finally {
    if ($mounted) {
        try { Dismount-DiskImage -ImagePath $Iso | Out-Null; 'ISO dismounted' } catch { "Dismount failed: $($_.Exception.Message)" }
    }
}
