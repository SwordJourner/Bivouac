# Bivouac updater: grabs the latest zip from GitHub and unpacks it over this folder
param([switch]$Quiet)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$addons = Split-Path -Parent $PSScriptRoot
$zip = Join-Path $env:TEMP 'Bivouac.zip'
try {
  Invoke-WebRequest 'https://raw.githubusercontent.com/SwordJourner/Bivouac/main/Bivouac.zip' -OutFile $zip -UseBasicParsing
  Expand-Archive $zip $addons -Force
  Remove-Item $zip -Force
  $v = (Select-String -Path (Join-Path $PSScriptRoot 'Bivouac.toc') -Pattern '## Version: (.*)').Matches[0].Groups[1].Value
  if (-not $Quiet) { Write-Host "Bivouac is up to date ($v). Type /reload in game." -ForegroundColor Green }
} catch {
  if (-not $Quiet) { Write-Host "Update failed: $($_.Exception.Message)" -ForegroundColor Red }
}
