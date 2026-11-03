# upgrade-win11.ps1 - in-place upgrade Windows 10 22H2 to Windows 11, keeping files and apps.
# ASCII only (Windows PowerShell 5.1 reads this file as ANSI).
#
# Usage:
#   .\upgrade-win11.ps1 -Iso C:\Users\Administrator\Downloads\Win11_zh-CN_x64.iso -VerifyOnly
#   .\upgrade-win11.ps1 -Iso C:\Users\Administrator\Downloads\Win11_zh-CN_x64.iso
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Iso,
    [switch]$VerifyOnly,
    [int]$SetupTimeoutMinutes = 180
)

$ErrorActionPreference = 'Stop'
function Step($m) { Write-Host "`n=== $m ===" -ForegroundColor Cyan }

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Administrator rights required' }
if (-not (Test-Path $Iso)) { throw "ISO not found: $Iso" }

Step 'Host'
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
"  $($cv.ProductName) $($cv.DisplayVersion) build $($cv.CurrentBuild).$($cv.UBR)"
"  firmware=$env:firmware_type"
$sb = try { Confirm-SecureBootUEFI } catch { $null }
"  secureboot=$sb"
$tpm = try { (Get-Tpm).TpmReady } catch { $null }
"  tpm_ready=$tpm"

Step 'Mounting Windows 11 ISO'
$img = Get-Item $Iso
"  size: {0:N0} bytes ({1:N2} GB)" -f $img.Length, ($img.Length / 1GB)
$mounted = $false
try {
    $disk = Get-DiskImage -ImagePath $Iso
    if (-not $disk.Attached) { $disk = Mount-DiskImage -ImagePath $Iso -PassThru }
    $mounted = $true
    $vol = $disk | Get-Volume
    $root = "$($vol.DriveLetter):"
    "  drive: $root   label: $($vol.FileSystemLabel)"

    $wim = Join-Path $root 'sources\install.wim'
    $esd = Join-Path $root 'sources\install.esd'
    if (Test-Path $wim) {
        Step 'Editions'
        Get-WindowsImage -ImagePath $wim | ForEach-Object { "  [{0}] {1}  {2}" -f $_.ImageIndex, $_.ImageName, $_.Version }
    } elseif (Test-Path $esd) {
        "  install.esd present (setup.exe handles it directly)"
    } else {
        throw "No install image under $root\sources"
    }

    if ($VerifyOnly) {
        Step 'Verify-only done'
        'Setup source looks usable.'
        return
    }

    $setup = Join-Path $root 'setup.exe'
    if (-not (Test-Path $setup)) { throw "setup.exe not found in $root" }

    Step 'Starting in-place upgrade (files and apps kept)'
    $args = @(
        '/auto', 'upgrade',
        '/quiet',
        '/norestart',
        '/showoobe', 'none',
        '/compat', 'ignorewarning',
        '/migratedrivers', 'all',
        '/dynamicupdate', 'disable'
    )
    "  setup.exe $($args -join ' ')"
    $p = Start-Process -FilePath $setup -ArgumentList $args -Wait -PassThru -WorkingDirectory $root
    "  setup exit code: $($p.ExitCode)  (0=success, 3010=reboot required)"
    '  logs: C:\$WINDOWS.~BT\Sources\Panther\setupact.log'
}
finally {
    if ($mounted) { try { Dismount-DiskImage -ImagePath $Iso | Out-Null; '  ISO dismounted' } catch { "  dismount failed: $($_.Exception.Message)" } }
}
