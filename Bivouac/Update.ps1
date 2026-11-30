# Bivouac updater
#   Update.ps1          update once
#   Update.ps1 -Watch   stay in the background and install new versions as soon as they are published
param([switch]$Watch)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$base = 'https://raw.githubusercontent.com/SwordJourner/Bivouac/main'
$addons = Split-Path -Parent $PSScriptRoot

function Get-Ver($text) { if ($text -match '## Version: ([^\r\n]+)') { $Matches[1].Trim() } }
function Local-Ver { Get-Ver (Get-Content (Join-Path $PSScriptRoot 'Bivouac.toc') -Raw) }
function Remote-Ver { Get-Ver (Invoke-WebRequest "$base/Bivouac/Bivouac.toc?t=$([DateTime]::Now.Ticks)" -UseBasicParsing).Content }
function Install {
  $zip = Join-Path $env:TEMP 'Bivouac.zip'
  Invoke-WebRequest "$base/Bivouac.zip?t=$([DateTime]::Now.Ticks)" -OutFile $zip -UseBasicParsing
  Expand-Archive $zip $addons -Force
  Remove-Item $zip -Force
}

if (-not $Watch) {
  try { Install; Write-Host "Bivouac $(Local-Ver) installed. Type /reload in game." -ForegroundColor Green }
  catch { Write-Host "Update failed: $($_.Exception.Message)" -ForegroundColor Red }
  return
}
while ($true) {
  try { $r = Remote-Ver; if ($r -and $r -ne (Local-Ver)) { Install } } catch {}
  Start-Sleep -Seconds 60
}
