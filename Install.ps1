# Bivouac installer: finds WoW Forever, installs Bivouac, then offers automatic updates
param([string]$Root, [switch]$FindOnly, [switch]$NoAuto)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Test-Wow($path) { $path -and (Test-Path (Join-Path $path '_forever_')) }

function Find-Wow {
  $list = @()
  foreach ($key in 'HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft', 'HKLM:\SOFTWARE\Blizzard Entertainment\World of Warcraft') {
    $p = (Get-ItemProperty $key -ErrorAction SilentlyContinue).InstallPath
    if ($p) { $p = $p.TrimEnd('\'); $list += $p; $list += Split-Path -Parent $p }
  }
  foreach ($d in (Get-PSDrive -PSProvider FileSystem).Root) {
    foreach ($f in 'Program Files (x86)\World of Warcraft', 'Program Files\World of Warcraft', 'World of Warcraft', 'Games\World of Warcraft') { $list += "$d$f" }
  }
  $list | Where-Object { Test-Wow $_ } | Select-Object -First 1
}

try {
  if (-not $Root) { $Root = Find-Wow }
  if ($FindOnly) { Write-Host "Found: $Root"; return }
  if (-not (Test-Wow $Root)) {
    $Root = (Read-Host 'WoW not found. Paste the path of your "World of Warcraft" folder').Trim('"', ' ')
    if (-not (Test-Wow $Root)) { throw "There is no _forever_ folder in: $Root" }
  }
  $addons = Join-Path $Root '_forever_\Interface\AddOns'
  New-Item -ItemType Directory -Force $addons | Out-Null
  $zip = Join-Path $env:TEMP 'Bivouac.zip'
  Invoke-WebRequest "https://raw.githubusercontent.com/SwordJourner/Bivouac/main/Bivouac.zip?t=$([DateTime]::Now.Ticks)" -OutFile $zip -UseBasicParsing
  Expand-Archive $zip $addons -Force
  Remove-Item $zip -Force
  Write-Host "Bivouac installed in $addons" -ForegroundColor Green
  if (-not $NoAuto) { & cmd /c "`"$(Join-Path $addons 'Bivouac\Update.bat')`"" }
} catch {
  Write-Host "Install failed: $($_.Exception.Message)" -ForegroundColor Red
  Write-Host 'If it says access is denied, right click the installer and choose Run as administrator.'
}
