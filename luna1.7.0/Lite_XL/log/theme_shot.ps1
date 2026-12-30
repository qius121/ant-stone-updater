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
function Shot($png) {
  $b = [System.Drawing.Rectangle]::FromLTRB(0, 0, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height)
  $bmp = New-Object System.Drawing.Bitmap($b.Width, $b.Height)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
  $bmp.Save($png, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
}
$p = Get-Process -Name lite-xl -ErrorAction SilentlyContinue
if (-not $p) { Write-Output "not running"; exit 1 }
[Win]::ShowWindow($p.MainWindowHandle, 9) | Out-Null
[Win]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 800
$mode = $args[0]
if ($mode -eq "menu") {
  # 点击顶部菜单栏（先点一个空白处关掉可能开着的菜单，再点"主题"）
  $x = [int]$args[1]; $y = [int]$args[2]
  [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point($x, $y)
  Start-Sleep -Milliseconds 300
  [Win]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  [Win]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 600
}
$out = if ($args[0] -eq "menu") { "E:\game\sa\tools\ASSA_luna\Lite_XL\log\theme_menu.png" } else { "E:\game\sa\tools\ASSA_luna\Lite_XL\log\theme_shot.png" }
Shot $out
Write-Output "saved $out"
