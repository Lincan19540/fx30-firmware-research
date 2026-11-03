# install-wsl-msi.ps1 - verify the Microsoft signature, then install the WSL MSI silently.
# Must run elevated. ASCII only (Windows PowerShell 5.1 reads ANSI).
$ErrorActionPreference = 'Continue'
$log = 'C:\Users\Administrator\Documents\deepseek-harness\default-workspace\staging\logs\install-wsl-msi.log'
New-Item -ItemType Directory -Force -Path (Split-Path $log) | Out-Null
function W($m) { "$m" | Out-File -FilePath $log -Append -Encoding utf8 }
"=== start $(Get-Date -Format s) ===" | Out-File -FilePath $log -Encoding utf8

$msi = 'C:\Users\Administrator\Downloads\wsl.3.0.3.0.x64.msi'
if (-not (Test-Path $msi)) { W "MSI not found: $msi"; exit 2 }
$fi = Get-Item $msi
W ("file: $($fi.FullName)")
W ("size: $($fi.Length) bytes")

# 1. Authenticode
$sig = Get-AuthenticodeSignature $msi
W ("signature status: $($sig.Status)")
W ("signer: " + $(if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { 'none' }))
if ($sig.Status -ne 'Valid') { W 'REFUSING TO INSTALL: signature is not valid'; exit 3 }
if ($sig.SignerCertificate.Subject -notmatch 'Microsoft') { W 'REFUSING TO INSTALL: signer is not Microsoft'; exit 4 }

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
W ("IsAdmin: " + ((New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)))

# 2. Silent install
W '--- msiexec /i (silent)'
$p = Start-Process msiexec.exe -ArgumentList @('/i', "`"$msi`"", '/qn', '/norestart', '/l*v', '"C:\Users\Administrator\Documents\deepseek-harness\default-workspace\staging\logs\msi.log"') -Wait -PassThru
W ("msiexec exit: $($p.ExitCode)")

# 3. Post checks
W '--- wsl --version'
$o = & wsl.exe --version 2>&1
W ("exit=$LASTEXITCODE")
$o | ForEach-Object { W ("   " + ($_ -replace "`0", '')) }
W ("wsl.exe in Program Files: " + (Test-Path 'C:\Program Files\WSL\wsl.exe'))
"=== done $(Get-Date -Format s) ===" | Out-File -FilePath $log -Append -Encoding utf8
