# hid-peek2.ps1 - read HID strings from the HID interface node (not the USB node).
# ASCII only. Read-only.
param([int]$Seconds = 90, [string]$VendorId = '054C')

$ErrorActionPreference = 'Continue'
Add-Type -Namespace W2 -Name Hid -MemberDefinition @'
[DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr templ);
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
public struct HIDD_ATTRIBUTES { public uint Size; public ushort VendorID; public ushort ProductID; public ushort VersionNumber; }
'@

function Probe($instanceId) {
    $p = Get-PnpDeviceProperty -InstanceId $instanceId -KeyName 'DEVPKEY_Device_Interface' -ErrorAction SilentlyContinue
    if (-not $p -or -not $p.Data) { return "no-interface-path for $instanceId" }
    $path = [string]$p.Data
    $h = [W2.Hid]::CreateFileW($path, 0, 3, [IntPtr]::Zero, 3, 0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { return "open failed win32=$([Runtime.InteropServices.Marshal]::GetLastWin32Error()) path=$path" }
    try {
        $a = New-Object W2.Hid+HIDD_ATTRIBUTES
        $a.Size = [Runtime.InteropServices.Marshal]::SizeOf($a)
        $okA = [W2.Hid]::HidD_GetAttributes($h, [ref]$a)
        $sb = New-Object System.Text.StringBuilder 256
        $prod = if ([W2.Hid]::HidD_GetProductString($h, $sb, 256)) { $sb.ToString().Trim([char]0) } else { '' }
        $sb2 = New-Object System.Text.StringBuilder 256
        $man = if ([W2.Hid]::HidD_GetManufacturerString($h, $sb2, 256)) { $sb2.ToString().Trim([char]0) } else { '' }
        $sb3 = New-Object System.Text.StringBuilder 256
        $ser = if ([W2.Hid]::HidD_GetSerialNumberString($h, $sb3, 256)) { $sb3.ToString().Trim([char]0) } else { '' }
        return ("attrs={0} VID={1:X4} PID={2:X4} ver={3:X4} product='{4}' manufacturer='{5}' serial='{6}' path={7}" -f $okA, $a.VendorID, $a.ProductID, $a.VersionNumber, $prod, $man, $ser, $path)
    } finally { [void][W2.Hid]::CloseHandle($h) }
}

"=== hid peek v2 (HID node) ==="
$deadline = (Get-Date).AddSeconds($Seconds)
$done = $false
while ((Get-Date) -lt $deadline -and -not $done) {
    $devs = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like "HID\VID_$VendorId*" }
    foreach ($d in $devs) {
        $r = Probe $d.InstanceId
        "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss.fff'), $d.InstanceId
        "    $r"
        if ($r -match "product='[^']+'|serial='[^']+'") { $done = $true }
    }
    if (-not $done) { Start-Sleep -Milliseconds 100 }
}
if ($done) { "RESULT: device answered HID string queries" } else { "RESULT: no string answered within $Seconds s" }
