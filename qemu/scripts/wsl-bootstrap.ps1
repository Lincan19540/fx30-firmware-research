<#
  wsl-bootstrap.ps1 — 重启后安装 WSL 与 Ubuntu 24.04（在两个可选功能为 Enabled 之后运行）。
  以管理员身份运行。优先走 Store 安装，失败则回落到导入官方 Ubuntu WSL rootfs。

  用法:
    .\wsl-bootstrap.ps1
    .\wsl-bootstrap.ps1 -ImportFallbackOnly
#>
[CmdletBinding()]
param(
    [switch]$ImportFallbackOnly,
    [string]$Distro = 'Ubuntu-24.04',
    [string]$InstallRoot = 'C:\WSL'
)

$ErrorActionPreference = 'Stop'
function Step($m) { Write-Host "`n=== $m ===" -ForegroundColor Cyan }

$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw '必须以管理员身份运行'
}

Step '功能状态'
foreach ($f in @('Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform')) {
    $r = Get-WindowsOptionalFeature -Online -FeatureName $f -ErrorAction SilentlyContinue
    "  $f => " + $(if ($r) { $r.State } else { 'NOT FOUND' })
    if (-not $r -or $r.State -ne 'Enabled') { throw '可选功能未启用，请先重启完成 repair-wsl.ps1 的启用动作' }
}

# 1. 确保 wsl.exe 可用 ---------------------------------------------------
Step '检查 wsl.exe'
if (-not (Test-Path C:\Windows\System32\wsl.exe)) {
    Write-Host 'wsl.exe 不存在，安装微软官方 WSL MSI' -ForegroundColor Yellow
    $ProgressPreference = 'SilentlyContinue'
    $rel = Invoke-RestMethod 'https://api.github.com/repos/microsoft/WSL/releases/latest' -Headers @{'User-Agent'='ps'}
    $msi = $rel.assets | Where-Object { $_.name -match 'x64\.msi$' } | Select-Object -First 1
    if (-not $msi) { throw '找不到 WSL x64 MSI' }
    $dst = Join-Path $env:TEMP $msi.name
    Invoke-WebRequest $msi.browser_download_url -OutFile $dst -UseBasicParsing
    Start-Process msiexec.exe -ArgumentList @('/i', $dst, '/qn', '/norestart') -Wait
    "MSI 安装完成: $($msi.name)"
}
& wsl.exe --version

# 2. 优先走正常安装 -----------------------------------------------------
if (-not $ImportFallbackOnly) {
    Step "wsl --set-default-version 2"
    & wsl.exe --set-default-version 2

    Step "尝试 wsl --install -d $Distro"
    $ok = $false
    foreach ($extra in @('--web-download', '')) {
        $args = @('--install', '-d', $Distro) + ($(if ($extra) { @($extra) } else { @() }))
        $out = & wsl.exe @args 2>&1
        $code = $LASTEXITCODE
        "  wsl $($args -join ' ') => exit $code"
        $out | Select-Object -Last 6 | ForEach-Object { "    $_" }
        $list = & wsl.exe -l -q 2>&1
        if ($list -match [regex]::Escape($Distro)) { $ok = $true; break }
    }
    if ($ok) { Step '完成'; & wsl.exe -l -v; return }
    Write-Warning 'Store 安装未成功，回落到导入官方 rootfs'
}

# 3. 回落：导入 Ubuntu 24.04 (noble) 官方 WSL rootfs ---------------------
Step '下载 Ubuntu noble WSL rootfs'
$ProgressPreference = 'SilentlyContinue'
$tar = Join-Path $env:TEMP 'ubuntu-noble-wsl-amd64.rootfs.tar.gz'
if (-not (Test-Path $tar)) {
    Invoke-WebRequest 'https://cloud-images.ubuntu.com/wsl/releases/24.04/current/ubuntu-noble-wsl-amd64-wsl.rootfs.tar.gz' -OutFile $tar -UseBasicParsing
}
"rootfs: $tar  ($([math]::Round((Get-Item $tar).Length/1MB,1)) MB)"

$dest = Join-Path $InstallRoot $Distro
New-Item -ItemType Directory -Force -Path $dest | Out-Null

Step "wsl --import $Distro"
& wsl.exe --import $Distro $dest $tar --version 2
"exit: $LASTEXITCODE"

Step '结果'
& wsl.exe -l -v
& wsl.exe -d $Distro -- bash -lc 'cat /etc/os-release | head -3; uname -r'
Write-Host "导入方式默认以 root 登录，账号需要在 ubuntu-setup.sh 里创建。" -ForegroundColor Yellow
