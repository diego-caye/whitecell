# Takes the exam of leaky-repo, a public folder of files with leaked passwords that comes with its own answers:
#
#   git clone https://github.com/Plazmaz/leaky-repo C:\leaky-repo
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\leaky_repo.ps1 C:\leaky-repo
#
# Counts the lines and files with secrets that WhiteCell tells about, and what it marks in any other file.
param([Parameter(Mandatory)][string]$Repo)
$ErrorActionPreference = 'Stop'
$Repo = (Resolve-Path $Repo).Path
$exe = (Resolve-Path (Join-Path $PSScriptRoot '..\bin\whitecell.exe')).Path
$answers = @{}
foreach ($line in Get-Content (Join-Path $Repo '.leaky-meta\secrets.csv')) {
    if ($line -match '^([^#].*),(\d+),(\d+)$') { $answers[$Matches[1]] = [int]$Matches[2] }
}
# Its own folder for saved check-ups, so the user's are left alone.
$base = Join-Path (Split-Path $PSScriptRoot) ".blood\leaky-$PID"
$before = $env:LOCALAPPDATA
try {
    $env:LOCALAPPDATA = $base
    [void](& $exe check $Repo)
    $saved = Get-ChildItem (Join-Path $base 'WhiteCell\checks') -Filter *.jsonl | Select-Object -Last 1
    $spots = @(Get-Content $saved.FullName -Encoding UTF8 | ForEach-Object { (ConvertFrom-Json $_).Key.spot } | Where-Object { $_ })
} finally {
    $env:LOCALAPPDATA = $before
    if (Test-Path $base) { Remove-Item $base -Recurse -Force }
}
$told = @{}; $elsewhere = 0
foreach ($s in $spots) {
    $name = $s.path.Substring($Repo.Length + 1).Replace('\', '/')
    if (-not $answers.ContainsKey($name)) { $elsewhere++; "elsewhere: $name, line $($s.line)"; continue }
    if (-not $told[$name]) { $told[$name] = @{} }
    $told[$name][$s.line] = $true
}
$lines = 0; $all = 0; $files = 0; $allFiles = 0
foreach ($name in $answers.Keys) {
    $has = $answers[$name]; if ($has -eq 0) { continue }
    $all += $has; $allFiles++
    if ($told[$name]) { $files++; $lines += [Math]::Min($has, $told[$name].Count) }
}
"Secrets told: $lines of $all"
"Files with secrets told: $files of $allFiles"
"Marked in other files: $elsewhere"
