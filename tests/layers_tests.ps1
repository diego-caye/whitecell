# Checks that each layer names only the ones it may: domain nobody, app domain, adapters both, and cli not the adapters.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$forbidden = [ordered]@{
    domain   = 'whitecell\.(app|adapters|cli)\b|whitecell_window|\bneeds\s*\{|\bstd\.(sys|os|tasks)\.'
    app      = 'whitecell\.(adapters|cli)\b|whitecell_window|\bextern\s+service\b'
    adapters = 'whitecell\.cli\b|whitecell_window'
    cli      = 'whitecell\.adapters\b|whitecell_window'
}
$wrong = 0
foreach ($layer in $forbidden.Keys) {
    $files = @(Get-ChildItem (Join-Path $root $layer) -Filter *.blood -Recurse)
    if ($files.Count -eq 0) { "FAIL there is no code in $layer"; $wrong++; continue }
    $bad = @($files | Select-String -Pattern $forbidden[$layer] -CaseSensitive | Where-Object { $_.Line.TrimStart() -notlike '//*' })
    foreach ($b in $bad) { "FAIL $layer\$($b.Filename):$($b.LineNumber) $($b.Line.Trim())"; $wrong++ }
    if ($bad.Count -eq 0) { "ok   $layer ($($files.Count) files)" }
}
if ($wrong) { "`n$wrong broken"; exit 1 }
"`nEach layer names only the ones it may"
