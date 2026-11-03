# enable-wsl-features.ps1 - enable the two optional features WSL needs. Must run elevated.
# ASCII only (Windows PowerShell 5.1 reads ANSI).
$ErrorActionPreference = 'Continue'
$log = 'C:\Users\Administrator\Documents\deepseek-harness\default-workspace\staging\logs\enable-features.log'
New-Item -ItemType Directory -Force -Path (Split-Path $log) | Out-Null
function W($m) { $m | Out-File -FilePath $log -Append -Encoding utf8 }

"=== start $(Get-Date -Format s) ===" | Out-File -FilePath $log -Encoding utf8
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
W ("IsAdmin: " + ((New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)))

foreach ($f in @('Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform')) {
    W "--- Enable-Feature $f"
    $out = & dism.exe /Online /Enable-Feature "/FeatureName:$f" /All /NoRestart 2>&1
    W ("exit=" + $LASTEXITCODE)
    foreach ($line in $out) { if ($line -match 'Error|0x|percent|%') { W ("   " + $line) } }
}

foreach ($f in @('Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform')) {
    $r = Get-WindowsOptionalFeature -Online -FeatureName $f -ErrorAction SilentlyContinue
    W ("state $f => " + $(if ($r) { $r.State } else { 'NOT FOUND' }))
}
W ("reboot_pending=" + (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'))
"=== done $(Get-Date -Format s) ===" | Out-File -FilePath $log -Append -Encoding utf8
