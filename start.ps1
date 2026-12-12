$ErrorActionPreference = 'Stop'
$base = 'https://replclient.github.io/uselinusware'
$esc = [char]27
$raw = (Invoke-WebRequest -UseBasicParsing "$base/frames.txt").Content
$frames = $raw -split "\r?\n@@FRAME@@\r?\n"
try {
  [Console]::Write("$esc[?1049h$esc[?25l$esc[2J")
  while ($true) {
    foreach ($frame in $frames) {
      [Console]::Write("$esc[H$frame")
      Start-Sleep -Milliseconds 65
    }
  }
} finally {
  [Console]::Write("$esc[0m$esc[?25h$esc[?1049l")
}
