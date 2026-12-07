# agent-bridge hook
# Called by Codex's notify setting at the end of every turn.
# Argument: the JSON payload Codex appends as the final argv element.

$ErrorActionPreference = 'SilentlyContinue'

$bridgeHome = Join-Path $env:USERPROFILE '.codex\bridge'
$payloadRaw = $args[-1]

try { $p = $payloadRaw | ConvertFrom-Json } catch { $p = $null }

$forwardExit = -1
if ($null -ne $p) {
  $mini = [ordered]@{
    'type'      = 'agent-turn-complete'
    'thread-id' = [string]$p.'thread-id'
    'turn-id'   = [string]$p.'turn-id'
    'cwd'       = [string]$p.'cwd'
  } | ConvertTo-Json -Compress

  $cfgPath = Join-Path $bridgeHome 'config.json'
  if (Test-Path -LiteralPath $cfgPath) {
    $cfg = Get-Content -LiteralPath $cfgPath -Raw | ConvertFrom-Json
    $cmd = @($cfg.forward_command)
    if ($cmd.Count -gt 0) {
      $exe = [string]$cmd[0]
      $fwdArgs = @()
      if ($cmd.Count -gt 1) { $fwdArgs = @($cmd[1..($cmd.Count - 1)]) }
      $fwdArgs += $mini
      & $exe @fwdArgs
      $forwardExit = $LASTEXITCODE
    }
  }
}

if ($null -eq $p) { exit 0 }

$root = [string]$p.cwd
if ([string]::IsNullOrWhiteSpace($root)) { exit 0 }

$dir = Join-Path $root '.bridge\from_codex'
New-Item -ItemType Directory -Force -Path $dir | Out-Null

$turnId = [string]$p.'turn-id'
foreach ($f in Get-ChildItem -Path $dir -Filter '*.json') {
  $old = Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json
  if ([string]$old.turn_id -eq $turnId) { exit 0 }
}

$maxSeq = 0
foreach ($f in Get-ChildItem -Path $dir -Filter '*.json') {
  $n = 0
  if ([int]::TryParse($f.BaseName, [ref]$n)) { if ($n -gt $maxSeq) { $maxSeq = $n } }
}
$seq = $maxSeq + 1

$lastUser = ''
$msgs = $p.'input-messages'
if ($msgs -and $msgs.Count -gt 0) { $lastUser = ([string]$msgs[-1]).Trim() }

$out = [ordered]@{
  seq               = $seq
  time              = (Get-Date -Format o)
  thread_id         = [string]$p.'thread-id'
  turn_id           = $turnId
  cwd               = [string]$p.'cwd'
  client            = [string]$p.'client'
  forward_exit      = $forwardExit
  last_user_message = $lastUser
  last_message      = [string]$p.'last-assistant-message'
}

$file = Join-Path $dir ('{0:D4}.json' -f $seq)
$json = $out | ConvertTo-Json -Depth 3
$enc = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($file, $json, $enc)
