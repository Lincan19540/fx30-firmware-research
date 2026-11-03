# install-wsl.ps1 - install WSL and Ubuntu 24.04. Must run elevated.
# ASCII only (Windows PowerShell 5.1 reads ANSI).
$ErrorActionPreference = 'Continue'
$log = 'C:\Users\Administrator\Documents\deepseek-harness\default-workspace\staging\logs\install-wsl.log'
New-Item -ItemType Directory -Force -Path (Split-Path $log) | Out-Null
function W($m) { "$m" | Out-File -FilePath $log -Append -Encoding utf8 }

"=== start $(Get-Date -Format s) ===" | Out-File -FilePath $log -Encoding utf8
try { [Console]::OutputEncoding = [System.Text.Encoding]::Unicode } catch {}

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
W ("IsAdmin: " + ((New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)))

W '--- wsl --set-default-version 2'
$o = & wsl.exe --set-default-version 2 2>&1
W ("exit=$LASTEXITCODE")
$o | ForEach-Object { W ("   " + ($_ -replace "`0", '')) }

W '--- wsl --update --web-download'
$o = & wsl.exe --update --web-download 2>&1
W ("exit=$LASTEXITCODE")
$o | ForEach-Object { W ("   " + ($_ -replace "`0", '')) }

W '--- wsl --install -d Ubuntu-24.04 --no-launch'
$o = & wsl.exe --install -d Ubuntu-24.04 --no-launch 2>&1
W ("exit=$LASTEXITCODE")
$o | ForEach-Object { W ("   " + ($_ -replace "`0", '')) }

W '--- wsl -l -v'
$o = & wsl.exe -l -v 2>&1
W ("exit=$LASTEXITCODE")
$o | ForEach-Object { W ("   " + ($_ -replace "`0", '')) }

W '--- wsl --version'
$o = & wsl.exe --version 2>&1
W ("exit=$LASTEXITCODE")
$o | ForEach-Object { W ("   " + ($_ -replace "`0", '')) }

"=== done $(Get-Date -Format s) ===" | Out-File -FilePath $log -Append -Encoding utf8
