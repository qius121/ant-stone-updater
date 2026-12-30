@echo off
chcp 936 >nul
title stop luna / sa_8001
rem ------------------------------------------------------------------
rem Stop monitoring, then close every living luna.exe / sa_8001.exe.
rem Order matters:
rem   1) drop the stop signal first. If the monitor is still alive it
rem      MUST quit before we kill, otherwise it restarts everything
rem      we just killed.
rem   2) then close the processes (this .bat only cleans up processes;
rem      closing the start window is what stops the monitor).
rem ------------------------------------------------------------------
rem folder always exists (script lives here)
copy /y nul "%~dp0watch_stop.txt" >nul 2>&1
echo waiting for the monitor to see the stop signal ...
timeout /t 3 /nobreak >nul
echo.
echo closing all sa_8001.exe ...
taskkill /f /im sa_8001.exe
echo closing all luna.exe ...
taskkill /f /im luna.exe
echo.
echo ===== done =====
echo luna / sa_8001 are closed now.
pause
