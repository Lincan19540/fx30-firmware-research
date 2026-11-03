# camera-diagnose.ps1 - one shot: watch USB re-enumeration AND peek HID identity
# the moment the camera appears. ASCII only. Read-only: never writes to the device.
#
# Usage: powershell -ExecutionPolicy Bypass -File .\camera-diagnose.ps1 -Seconds 180

param(
    [int]$Seconds = 180,
    [string]$VendorId = '054C',
    [string]$LogPath = ''
)

$ErrorActionPreference = 'Continue'
if (-not $LogPath) { $LogPath = Join-Path $PSScriptRoot ('diagnose-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log') }

Add-Type -Namespace Win32 -Name Hid -MemberDefinition @'
[DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
public static extern IntPtr CreateFileW(string name, uint access, uint share,
    IntPtr sec, uint disp, uint flags, IntPtr templ);
[DllImport("kernel32.dll", SetLastError=true)]
public static extern bool CloseHandle(IntPtr h);
[DllImport("hid.dll", SetLastError=true)]
public static extern bool HidD_GetAttributes(IntPtr h, ref HIDD_ATTRIBUTES a);
[DllImport("hid.dll", SetLastError=true, CharSet=CharSet.Unicode)]
public static extern bool HidD_GetProductString(IntPtr h, System.Text.StringBuilder b, uint len);
[DllImport("hid.dll", SetLastError=true, CharSet=CharSet.Unicode)]
public static extern bool HidD_GetSerialNumberString(IntPtr h, System.Text.StringBuilder b, uint len);
[StructLayout(LayoutKind.Sequential)]
public struct HIDD_ATTRIBUTES {
    public uint Size; public ushort VendorID; public ushort ProductID; public ushort VersionNumber;
}
'@

function Say($line, $color = 'Gray') {
    Write-Host $line -ForegroundColor $color
    Add-Content -Path $LogPath -Value $line -Encoding UTF8
}

function Snapshot {
    $s = @{}
    Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceId -match "VID_$VendorId" } |
        ForEach-Object { $s[$_.InstanceId] = $_.Status }
    return $s
}

function Read-Hid($instanceId) {
    $p = Get-PnpDeviceProperty -InstanceId $instanceId -KeyName 'DEVPKEY_Device_Interface' -ErrorAction SilentlyContinue
    if (-not $p -or -not $p.Data) { return 'no-interface-path' }
    $h = [Win32.Hid]::CreateFileW([string]$p.Data, 0, 3, [IntPtr]::Zero, 3, 0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { return ('open-failed-' + [Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
    try {
        $a = New-Object Win32.Hid+HIDD_ATTRIBUTES
        $a.Size = [Runtime.InteropServices.Marshal]::SizeOf($a)
        $ok = [Win32.Hid]::HidD_GetAttributes($h, [ref]$a)
        $sb = New-Object System.Text.StringBuilder 256
        $prod = if ([Win32.Hid]::HidD_GetProductString($h, $sb, 256)) { $sb.ToString().Trim([char]0) } else { '' }
        $sb2 = New-Object System.Text.StringBuilder 256
        $ser = if ([Win32.Hid]::HidD_GetSerialNumberString($h, $sb2, 256)) { $sb2.ToString().Trim([char]0) } else { '' }
        return ("attr={0} VID={1:X4} PID={2:X4} product='{3}' serial='{4}'" -f $ok, $a.VendorID, $a.ProductID, $prod, $ser)
    } finally { [void][Win32.Hid]::CloseHandle($h) }
}

Say "=== camera diagnose ===" 'Cyan'
Say ("start   : {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Say ("window  : {0}s" -f $Seconds)
Say ("log     : {0}" -f $LogPath)
Say ""

$prev = Snapshot
Say ("initial: {0} Sony instance(s) present" -f $prev.Count)
foreach ($k in $prev.Keys) { Say ("         {0} status={1}" -f $k, $prev[$k]) }
Say ""

$appear = 0
$gone = 0
$times = New-Object System.Collections.Generic.List[datetime]
$hidResults = New-Object System.Collections.Generic.List[string]
$deadline = (Get-Date).AddSeconds($Seconds)

while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 200
    $cur = Snapshot
    foreach ($k in $cur.Keys) {
        if (-not $prev.ContainsKey($k)) {
            $appear++
            $times.Add((Get-Date))
            Say ("[{0}] APPEAR {1}" -f (Get-Date -Format 'HH:mm:ss.fff'), $k) 'Green'
            if ($k -match '^USB\\') {
                $r = Read-Hid $k
                Say ("           hid: {0}" -f $r) 'DarkGray'
                $hidResults.Add($r)
            }
        }
    }
    foreach ($k in $prev.Keys) {
        if (-not $cur.ContainsKey($k)) {
            $gone++
            Say ("[{0}] GONE   {1}" -f (Get-Date -Format 'HH:mm:ss.fff'), $k) 'Yellow'
        }
    }
    $prev = $cur
}

Say ""
Say "=== summary ===" 'Cyan'
Say ("appear events : {0}" -f $appear)
Say ("gone   events : {0}" -f $gone)

if ($times.Count -ge 2) {
    $gaps = @()
    for ($i = 1; $i -lt $times.Count; $i++) {
        $g = ($times[$i] - $times[$i - 1]).TotalSeconds
        if ($g -gt 0.5) { $gaps += [math]::Round($g, 1) }
    }
    if ($gaps.Count -gt 0) {
        Say ("reappear gaps : {0}" -f ($gaps -join ', '))
        Say ("average gap   : {0:N1}s" -f (($gaps | Measure-Object -Average).Average))
    }
}

$good = @($hidResults | Where-Object { $_ -match "product='[^']+'" })
Say ("hid attempts  : {0}, with product string: {1}" -f $hidResults.Count, $good.Count)
foreach ($r in $hidResults) { Say ("  {0}" -f $r) }

Say ""
if ($appear -eq 0) {
    Say "VERDICT: NO_USB_ACTIVITY - the camera did not enumerate during the window." 'Yellow'
} elseif ($times.Count -ge 3) {
    Say "VERDICT: BOOT_LOOP - the camera re-enumerates repeatedly." 'Red'
} else {
    Say "VERDICT: SINGLE_EVENT - one appearance only; re-run for a longer window." 'Yellow'
}
