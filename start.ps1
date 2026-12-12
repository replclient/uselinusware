$ErrorActionPreference = 'Stop'
$base = 'https://replclient.github.io/uselinusware'
$esc = [char]27
$raw = (Invoke-WebRequest -UseBasicParsing "$base/frames.txt").Content
$frames = $raw -split "\r?\n@@FRAME@@\r?\n"
function Clip-Line($line, $start, $width) {
  $result = [System.Text.StringBuilder]::new(); $col = 0
  for ($i = 0; $i -lt $line.Length; $i++) {
    $ch = $line[$i]
    if ($ch -eq $esc) {
      do { [void]$result.Append($line[$i]); $i++ } while ($i -lt $line.Length -and $line[$i-1] -ne 'm')
      $i--; continue
    }
    if ($col -ge $start -and $col -lt ($start + $width)) { [void]$result.Append($ch) }
    $col++
  }
  return $result.ToString() + "$esc[0m"
}
$previousCtrlC = [Console]::TreatControlCAsInput
try {
  [Console]::TreatControlCAsInput = $true
  [Console]::Write("$esc[?1049h$esc[?25l$esc[?7l$esc[2J")
  $oldSize = ''
  while ($true) {
    foreach ($frame in $frames) {
      while ([Console]::KeyAvailable) { $key = [Console]::ReadKey($true); if ($key.Key -eq 'C' -and ($key.Modifiers -band [ConsoleModifiers]::Control)) { return } }
      $cols = [Console]::WindowWidth; $rows = [Console]::WindowHeight
      $size = "$cols,$rows"; if ($size -ne $oldSize) { [Console]::Write("$esc[2J"); $oldSize = $size }
      $width = [Math]::Min(70, $cols); $height = [Math]::Min(34, [Math]::Max(0, $rows - 2))
      $x = [Math]::Floor(($cols - $width) / 2) + 1; $y = [Math]::Floor(($rows - $height - [Math]::Min(2, $rows)) / 2) + 1
      $sx = [Math]::Floor((70 - $width) / 2); $sy = [Math]::Floor((34 - $height) / 2)
      $lines = $frame -split "\r?\n"
      $output = [System.Text.StringBuilder]::new()
      for ($i = 0; $i -lt $height; $i++) { [void]$output.Append("$esc[$($y+$i);${x}H"); [void]$output.Append((Clip-Line $lines[$sy+$i] $sx $width)) }
      $links = @('https://linusware.org', 'https://discord.gg/qAtPj2my3e')
      for ($j = 0; $j -lt [Math]::Min(2, $rows); $j++) {
        $url = $links[$j]; $text = $url.Substring(0, [Math]::Min($cols, $url.Length))
        $linkX = [Math]::Floor(($cols - $text.Length) / 2) + 1; $linkY = $y + $height + $j
        [void]$output.Append("$esc[${linkY};${linkX}H$esc]8;;$url$esc\$text$esc]8;;$esc\")
      }
      [Console]::Write($output.ToString())
      Start-Sleep -Milliseconds 65
    }
  }
} finally {
  [Console]::TreatControlCAsInput = $previousCtrlC
  [Console]::Write("$esc[0m$esc[?7h$esc[?25h$esc[?1049l")
}
