@echo off
title Bivouac updater
set KEY=HKCU\Software\Microsoft\Windows\CurrentVersion\Run
set CMD=powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0Update.ps1" -Watch
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Update.ps1"
echo.
reg query "%KEY%" /v BivouacUpdate >nul 2>&1
if %errorlevel%==0 goto ison
choice /M "Turn on automatic updates (lets the in game Update button install new versions)"
if errorlevel 2 goto end
reg add "%KEY%" /v BivouacUpdate /t REG_SZ /d "%CMD:"=\"%" /f >nul
start "" /min %CMD%
echo Automatic updates are on. Run this file again to turn them off.
goto end
:ison
choice /M "Automatic updates are on. Turn them off"
if errorlevel 2 goto end
reg delete "%KEY%" /v BivouacUpdate /f >nul
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*Bivouac*Update.ps1*-Watch*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"
echo Automatic updates are off.
:end
echo.
pause
