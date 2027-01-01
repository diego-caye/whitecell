# Checks that what WhiteCell does behind the scenes opens no console window on the user's screen.
# It looks for Claude Code the way the window does, without asking anything, and watches the screen meanwhile.
# Build first: blood build whitecell_window.main -o WhiteCell.exe
# Run: powershell -NoProfile -ExecutionPolicy Bypass -File tests\hidden_tests.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class Screen {
    delegate bool Each(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(Each e, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    public static List<long> Consoles() {
        var found = new List<long>();
        EnumWindows((h, l) => { var s = new StringBuilder(200); GetClassName(h, s, 200); var c = s.ToString();
            if (IsWindowVisible(h) && (c == "ConsoleWindowClass" || c == "CASCADIA_HOSTING_WINDOW_CLASS")) found.Add(h.ToInt64()); return true; }, IntPtr.Zero);
        return found;
    }
}
"@
$place = Join-Path $root ".blood\hidden-$PID"
[void][IO.Directory]::CreateDirectory($place)
$failed = 0
try {
    foreach ($typed in '', '{"key":"","password":""}') {
        $out = Join-Path $place "said-$($typed.Length).txt"
        $before = [Screen]::Consoles()
        $i = New-Object Diagnostics.ProcessStartInfo (Join-Path $root 'WhiteCell.exe'), "--job script `"$out`" $PID claude.ps1 -Do look -Way code -Model opus"
        $i.UseShellExecute = $false; $i.RedirectStandardInput = $true
        $p = [Diagnostics.Process]::Start($i)
        $p.StandardInput.Write($typed); $p.StandardInput.Close()
        $seen = $false
        $w = [Diagnostics.Stopwatch]::StartNew()
        while (-not $p.HasExited -and $w.Elapsed.TotalSeconds -lt 120) {
            foreach ($h in [Screen]::Consoles()) { if (-not $before.Contains($h)) { $seen = $true } }
            Start-Sleep -Milliseconds 20
        }
        $name = if ($typed) { 'with something typed' } else { 'with nothing typed' }
        if ($seen) { $failed++; Write-Host "FAIL a console window was shown, $name" }
        if (-not $p.HasExited) { $failed++; Write-Host "FAIL it did not end, $name"; $p.Kill() }
        elseif (-not (Test-Path $out) -or [IO.File]::ReadAllText($out) -notmatch '"ok":') { $failed++; Write-Host "FAIL there is no answer, $name" }
    }
} finally { Remove-Item -LiteralPath $place -Recurse -Force -ErrorAction SilentlyContinue }
Write-Host $(if ($failed) { "$failed failed" } else { 'Nothing is shown behind the scenes' })
exit [int]($failed -gt 0)
