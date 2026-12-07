# agent-bridge uninstaller
# Usage: powershell -ExecutionPolicy Bypass -File uninstall.ps1

$ErrorActionPreference = 'Stop'

$codexHome  = Join-Path $env:USERPROFILE '.codex'
$configPath = Join-Path $codexHome 'config.toml'
$backupPath = Join-Path $codexHome 'config.toml.bak-agent-bridge'

Write-Host '== agent-bridge uninstaller =='

if (Test-Path -LiteralPath $backupPath) {
  Copy-Item -LiteralPath $backupPath -Destination $configPath -Force
  Write-Host '[1/2] restored config.toml from backup'
} else {
  Write-Host '[1/2] no backup found; check the notify line in config.toml manually'
}

Write-Host '[2/2] done. ~/.codex/bridge is kept; delete it manually if you want a full cleanup.'
