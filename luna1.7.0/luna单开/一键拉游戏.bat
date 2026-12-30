@echo off
rem one-click launcher: must be started by double-click (explorer), NOT by an agent shell,
rem otherwise the sandbox reclaims the whole process tree and luna/sa_8001 vanish.
rem 2026-11-14: 一键拉游戏.bat / full_run.ps1 / usrinfo.txt 都归到 <成品>\luna单开\ 里.
rem   full_run.ps1 默认 -root 取上一级目录(成品目录), 这里不用传 -root.
cd /d "%~dp0"
start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0full_run.ps1"
exit
