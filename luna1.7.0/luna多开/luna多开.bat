@echo off
setlocal
rem ---------------------------------------------------------
rem luna multi-open.  Put this folder anywhere, double-click it.
rem All paths are relative to this .bat, nothing is hardcoded.
rem Extra args are passed through, for example:
rem   -Root "D:\some\luna"     point at your luna folder (has luna.exe)
rem   -Count 3                 only open first 3 accounts
rem ---------------------------------------------------------
cd /d "%~dp0"
title luna multi-open (runs)
chcp 936 >nul

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0runs.ps1" -Watch %*

echo.
echo ==================== done ====================
echo log: %~dp0runs_last.txt
echo ==================================================
pause
