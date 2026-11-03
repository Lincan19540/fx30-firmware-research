# hid-peek.ps1 - catch the camera in its short USB window and read HID identity.
# ASCII only (Windows PowerShell 5.1 reads this file as ANSI).
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\hid-peek.ps1 -Seconds 60
#
# If the product string comes back (e.g. ILCE-FX30) the firmware is servicing USB
# control requests, not just enumerating. Reading these strings never writes to
# the device.

param(
    [int]$Seconds = 60,
    [string]$VendorId = '054C'
)

$ErrorActionPreference = 'Continue'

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
public static extern bool HidD_GetManufacturerString(IntPtr h, System.Text.StringBuilder b, uint len);

[DllImport("hid.dll", SetLastError=true, CharSet=CharSet.Unicode)]
public static extern bool HidD_GetSerialNumberString(IntPtr h, System.Text.StringBuilder b, uint len);

[StructLayout(LayoutKind.Sequential)]
public struct HIDD_ATTRIBUTES {
    public uint Size;
    public ushort VendorID;
    public ushort ProductID;
    public ushort VersionNumber;
}
'@

function Get-InterfacePath {
    param([string]$instanceId)
    $p = Get-PnpDeviceProperty -InstanceId $instanceId -KeyName 'DEVPKEY_Device_Interface' -ErrorAction SilentlyContinue
    if ($p -and $p.Data) { return [string]$p.Data }
    return $null
}

function Read-Hid($path) {
    $h = [Win32.Hid]::CreateFileW($path, 0, 3, [IntPtr]::Zero, 3, 0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { return "open failed (win32=$([Runtime.InteropServices.Marshal]::GetLastWin32Error()))" }
    try {
        $attr = New-Object Win32.Hid+HIDD_ATTRIBUTES
        $attr.Size = [Runtime.InteropServices.Marshal]::SizeOf($attr)
        $ok = [Win32.Hid]::HidD_GetAttributes($h, [ref]$attr)
        $sb = New-Object System.Text.StringBuilder 512
        $prod = if ([Win32.Hid]::HidD_GetProductString($h, $sb, 512)) { $sb.ToString() } else { '' }
        $sb2 = New-Object System.Text.StringBuilder 512
        $man = if ([Win32.Hid]::HidD_GetManufacturerString($h, $sb2, 512)) { $sb2.ToString() } else { '' }
        $sb3 = New-Object System.Text.StringBuilder 512
        $ser = if ([Win32.Hid]::HidD_GetSerialNumberString($h, $sb3, 512)) { $sb3.ToString() } else { '' }
        return ("attributes={0} VID={1:X4} PID={2:X4} ver={3:X4} | product='{4}' | manufacturer='{5}' | serial='{6}'" -f $ok, $attr.VendorID, $attr.ProductID, $attr.VersionNumber, $prod, $man, $ser)
    } finally {
        [void][Win32.Hid]::CloseHandle($h)
    }
}

Write-Host "=== HID identity peek (window-aware) ===" -ForegroundColor Cyan
$deadline = (Get-Date).AddSeconds($Seconds)
$tries = 0
$hit = $false

while ((Get-Date) -lt $deadline -and -not $hit) {
    $devs = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match "VID_$VendorId" }
    foreach ($d in $devs) {
        $tries++
        $path = Get-InterfacePath $d.InstanceId
        if (-not $path) { continue }
        $result = Read-Hid $path
        Write-Host ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss.fff'), $d.InstanceId) -ForegroundColor Green
        Write-Host ("    path: {0}" -f $path)
        Write-Host ("    {0}" -f $result)
        if ($result -match "product='[^']+'" -or $result -match "serial='[^']+'") { $hit = $true; break }
    }
    if (-not $hit) { Start-Sleep -Milliseconds 120 }
}

Write-Host ""
if ($hit) {
    Write-Host "RESULT: the device answered HID string queries => firmware is servicing USB control requests." -ForegroundColor Green
} else {
    Write-Host ("RESULT: no string answered in {0}s ({1} open attempts). The device enumerates but may not service control requests before it resets." -f $Seconds, $tries) -ForegroundColor Yellow
}
