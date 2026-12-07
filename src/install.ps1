# agent-bridge installer
# Usage: powershell -ExecutionPolicy Bypass -File install.ps1

$ErrorActionPreference = 'Stop'

$codexHome  = Join-Path $env:USERPROFILE '.codex'
$bridgeHome = Join-Path $codexHome 'bridge'
$configPath = Join-Path $codexHome 'config.toml'
$backupPath = Join-Path $codexHome 'config.toml.bak-agent-bridge'
$hookSrc    = Join-Path $PSScriptRoot 'hook.ps1'
$hookDst    = Join-Path $bridgeHome 'hook.ps1'
$enc        = New-Object System.Text.UTF8Encoding($false)

Write-Host '== agent-bridge installer =='

if (-not (Test-Path -LiteralPath $configPath)) {
  throw "Config not found: $configPath. Start Codex once, then retry."
}
if (-not (Test-Path -LiteralPath $hookSrc)) {
  throw "hook.ps1 not found next to this script. Run install.ps1 from the src directory."
}

Copy-Item -LiteralPath $configPath -Destination $backupPath -Force
Write-Host "[1/5] backed up config -> $backupPath"

$text = [System.IO.File]::ReadAllText($configPath)
$rx = New-Object System.Text.RegularExpressions.Regex('(?m)^notify\s*=\s*\[[^\r\n]*\]')
if (-not $rx.IsMatch($text)) {
  throw 'No notify entry in config.toml. Nothing to take over.'
}

$origLine = ([regex]::Match($text, '(?m)^notify\s*=\s*(\[[^\r\n]*\])')).Groups[1].Value
New-Item -ItemType Directory -Force -Path $bridgeHome | Out-Null

$cfgObj = [ordered]@{ forward_command = @($origLine | ConvertFrom-Json) }
$cfgJson = $cfgObj | ConvertTo-Json -Depth 5
[System.IO.File]::WriteAllText((Join-Path $bridgeHome 'config.json'), $cfgJson, $enc)
Write-Host '[2/5] saved original notify target'

Copy-Item -LiteralPath $hookSrc -Destination $hookDst -Force
Write-Host "[3/5] installed hook -> $hookDst"

$escaped = $hookDst.Replace('\', '\\')
$newLine = 'notify = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "' + $escaped + '"]'
$newText = $rx.Replace($text, $newLine, 1)
[System.IO.File]::WriteAllText($configPath, $newText, $enc)
Write-Host '[4/5] rewrote notify in config.toml'

Write-Host '[5/5] done. Restart Codex to activate.'
Write-Host ''
Write-Host 'To uninstall: powershell -ExecutionPolicy Bypass -File uninstall.ps1'
