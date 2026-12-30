# luna titlebar theme-sync (standalone). UTF-8, no BOM.
# Detects lite-xl's theme brightness from the loaded color file, then sets the
# native title bar dark or light via DwmSetWindowAttribute. Idempotent; safe to re-run.
$ErrorActionPreference = 'SilentlyContinue'

$base = 'E:\game\sa\tools\luna\Lite_XL'

# 1) find active theme name from user_settings.lua
$settings = Join-Path $base 'user\user_settings.lua'
$themeName = $null
if (Test-Path $settings) {
  $m = Select-String -Path $settings -Pattern '\["theme"\]\s*=\s*"([^"]+)"'
  if ($m) { $themeName = $m.Matches[0].Groups[1].Value }
}
if (-not $themeName) { $themeName = 'default' }

# 2) read that theme's background color to judge brightness (luma)
$themeFile = Join-Path $base "data\colors\$themeName.lua"
$bg = $null
if (Test-Path $themeFile) {
  $m = Select-String -Path $themeFile -Pattern 'style\.background\s*=\s*\{\s*common\.color\s*"#([0-9a-fA-F]{6})"'
  if ($m) { $bg = [Convert]::ToInt32($m.Matches[0].Groups[1].Value, 16) }
}
if ($null -eq $bg) { $bg = 0x1E1E1E } # fallback: dark
$r = ($bg -shr 16) -band 0xFF
$g = ($bg -shr 8) -band 0xFF
$b = $bg -band 0xFF
$luma = 0.299*$r + 0.587*$g + 0.114*$b
$isLight = $luma -ge 128   # light theme -> light title bar; dark theme -> dark title bar

# 3) apply to the live lite-xl window via DWM
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DWM {
  [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int val, int size);
  public static int SetDark(IntPtr h, bool dark) {
    int v = dark ? 1 : 0;
    int r = DwmSetWindowAttribute(h, 20, ref v, 4);
    if (r != 0) { r = DwmSetWindowAttribute(h, 19, ref v, 4); }
    return r;
  }
}
"@

$xl = Get-Process lite-xl -ErrorAction SilentlyContinue
if (-not $xl -or $xl.MainWindowHandle -eq 0) { exit }
$r20 = [DWM]::SetDark($xl.MainWindowHandle, (-not $isLight))
Write-Output ("theme={0} luma={1:N1} -> titlebar={2} dwm={3}" -f $themeName, $luma, $(if($isLight){'LIGHT'}else{'DARK'}), $r20)
