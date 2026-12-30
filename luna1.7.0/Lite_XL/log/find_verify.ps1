Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public class Win {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, IntPtr e);
}
'@
$png = "E:\game\sa\tools\ASSA_luna\Lite_XL\log\find_verify.png"
$p = Get-Process -Name lite-xl -ErrorAction SilentlyContinue
if (-not $p) { Write-Output "lite-xl not running"; exit 1 }
[Win]::ShowWindow($p.MainWindowHandle, 9) | Out-Null
[Win]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 800
# 点一下代码区（编辑器中部）
[System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point(700, 400)
Start-Sleep -Milliseconds 300
[Win]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
[Win]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 500
[System.Windows.Forms.SendKeys]::SendWait("^f")
Start-Sleep -Milliseconds 800
[System.Windows.Forms.SendKeys]::SendWait("local")
Start-Sleep -Milliseconds 1000
$bounds = [System.Drawing.Rectangle]::FromLTRB(0, 0, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height)
$bmp = New-Object System.Drawing.Bitmap($bounds.Width, $bounds.Height)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($bounds.Location, [System.Drawing.Point]::Empty, $bounds.Size)
$bmp.Save($png, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Output "saved $png"
