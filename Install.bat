@echo off
title Bivouac installer
set PS1=%TEMP%\BivouacInstall.ps1
powershell -NoProfile -Command "[Net.ServicePointManager]::SecurityProtocol='Tls12'; Invoke-WebRequest 'https://raw.githubusercontent.com/SwordJourner/Bivouac/main/Install.ps1' -OutFile '%PS1%' -UseBasicParsing"
if not exist "%PS1%" (
  echo Download failed. Check your internet connection and try again.
  goto end
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%"
del "%PS1%" >nul 2>&1
:end
echo.
pause
