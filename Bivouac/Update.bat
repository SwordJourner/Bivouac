@echo off
title Bivouac updater
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Update.ps1"
echo.
reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v BivouacUpdate >nul 2>&1
if %errorlevel%==0 (
  choice /M "Auto update is ON. Turn it off"
  if errorlevel 2 goto end
  reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v BivouacUpdate /f >nul
  echo Auto update is off.
) else (
  choice /M "Update Bivouac automatically every time Windows starts"
  if errorlevel 2 goto end
  reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v BivouacUpdate /t REG_SZ /d "powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File \"%~dp0Update.ps1\" -Quiet" /f >nul
  echo Auto update is on. Run this file again to turn it off.
)
:end
echo.
pause
