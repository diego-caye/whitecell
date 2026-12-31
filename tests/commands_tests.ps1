# Uses bin\whitecell.exe as another program would: its commands, and its MCP server with old and new clients.
# Works in a folder of its own with invented keys, and deletes it. Build first: blood build whitecell.main -o bin/whitecell.exe
# Run: powershell -NoProfile -ExecutionPolicy Bypass -File tests\commands_tests.ps1
$ErrorActionPreference = 'Stop'
$exe = (Resolve-Path (Join-Path $PSScriptRoot '..\bin\whitecell.exe')).Path
$script:failed = 0
$script:passed = 0
function Test-That([string]$name, [scriptblock]$check) {
    $ok = try { [bool](& $check) } catch { Write-Host "    $($_.Exception.Message)"; $false }
    if ($ok) { $script:passed++ } else { $script:failed++; Write-Host "FAIL $name" }
}

# Not in the Windows temporary folder: code there belongs to other programs and is not searched for risks.
$base = Join-Path (Split-Path $PSScriptRoot) ".blood\commands-$PID"
$place = Join-Path $base 'web'
[void][IO.Directory]::CreateDirectory($place)
$key = 'gh' + 'p_' + 'Zk29dMq01xLw77Bv5Tt3Rn8YcQ4sHe6JgPa0'
[IO.File]::WriteAllText("$place\notes.txt", "remember`ntoken $key`n")
[IO.File]::WriteAllText("$place\api.py", "import requests`nrequests.get(url, verify=False)`n")
[void][IO.Directory]::CreateDirectory("$base\clean")
[IO.File]::WriteAllText("$base\clean\hello.txt", "nothing here`n")

function Invoke-Exe([string]$arguments, [string]$typed = '') {
    $i = New-Object Diagnostics.ProcessStartInfo $exe, $arguments
    $i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.WorkingDirectory = $base
    $i.RedirectStandardInput = $true; $i.RedirectStandardOutput = $true; $i.RedirectStandardError = $true
    $i.StandardOutputEncoding = [Text.Encoding]::UTF8
    $i.EnvironmentVariables['LOCALAPPDATA'] = "$base\local"
    $p = [Diagnostics.Process]::Start($i)
    $out = $p.StandardOutput.ReadToEndAsync(); $bad = $p.StandardError.ReadToEndAsync()
    $b = [Text.Encoding]::UTF8.GetBytes($typed)
    $p.StandardInput.BaseStream.Write($b, 0, $b.Length); $p.StandardInput.Close()
    if (-not $p.WaitForExit(30000)) { $p.Kill(); throw 'It took too long.' }
    @{ Code = $p.ExitCode; Text = $out.Result; Error = $bad.Result }
}
function Send-Messages([object[]]$messages) {
    $lines = @($messages | ForEach-Object { if ($_ -is [string]) { $_ } else { ConvertTo-Json -Compress -Depth 9 $_ } })
    $r = Invoke-Exe 'mcp' (($lines -join "`n") + "`n")
    if ($r.Text.Contains($key)) { throw 'A whole key was written.' }
    , @($r.Text -split "`n" | Where-Object { $_ } | ForEach-Object { ConvertFrom-Json $_ })
}

try {
    Test-That 'checking a folder tells what was found and answers 1' {
        $r = Invoke-Exe "check `"$place`" --json --as Codex"
        $j = ConvertFrom-Json $r.Text
        $r.Code -eq 1 -and $j.by -eq 'Codex' -and $j.findings.Count -eq 2 -and $j.counts.left_behind -eq 1 -and $j.counts.weak_spot -eq 1 -and
        $j.findings[0].what -eq 'GitHub key' -and $j.findings[0].places[0].line -eq 2 -and $j.findings[1].kind -eq 'risk' -and -not $r.Text.Contains($key)
    }
    Test-That 'the last check-up can be seen again, whole or one finding' {
        $all = Invoke-Exe 'show'; $one = Invoke-Exe 'show 1'
        $all.Text -match 'Left behind' -and $one.Code -eq 0 -and $one.Text -match 'GitHub key' -and $one.Text -match 'line 2' -and (Invoke-Exe 'show 9').Code -eq 2
    }
    Test-That 'a note stays on its finding' {
        (Invoke-Exe 'note 1 real now It is in a plain note. --as Codex').Code -eq 0 -and (Invoke-Exe 'show 1').Text -match 'Codex says: real, now. It is in a plain note.' -and
        (Invoke-Exe 'note 1 sure now x').Code -eq 2
    }
    Test-That 'a clean folder answers 0, also by a relative path' { (Invoke-Exe 'check clean').Code -eq 0 }
    Test-That 'mistakes answer 2 and say what to do' {
        $r = Invoke-Exe 'check nowhere'
        $r.Code -eq 2 -and $r.Error -match 'nothing at nowhere' -and (Invoke-Exe 'chek').Error -match 'whitecell help' -and (Invoke-Exe 'check').Code -eq 2 -and (Invoke-Exe 'check --jsn x').Error -match '--jsn'
    }
    Test-That 'a client that starts with initialize is served' {
        $a = Send-Messages @(
            @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; params = @{ protocolVersion = '2025-11-25'; capabilities = @{}; clientInfo = @{ name = 'claude-code'; version = '2' } } },
            @{ jsonrpc = '2.0'; method = 'notifications/initialized' },
            @{ jsonrpc = '2.0'; id = 2; method = 'ping' },
            @{ jsonrpc = '2.0'; id = 3; method = 'tools/list' },
            @{ jsonrpc = '2.0'; id = 'four'; method = 'tools/call'; params = @{ name = 'check_files'; arguments = @{ paths = @($place) } } })
        $a.Count -eq 4 -and $a[0].result.protocolVersion -eq '2025-11-25' -and $a[0].result.serverInfo.name -eq 'whitecell' -and $a[2].result.tools.Count -eq 4 -and
        $a[3].id -eq 'four' -and -not $a[3].result.isError -and $a[3].result.structuredContent.by -eq 'Claude Code' -and $a[3].result.structuredContent.findings.Count -eq 2 -and
        (ConvertFrom-Json $a[3].result.content[0].text).findings.Count -eq 2
    }
    $meta = @{ 'io.modelcontextprotocol/protocolVersion' = '2026-07-28'; 'io.modelcontextprotocol/clientCapabilities' = @{}; 'io.modelcontextprotocol/clientInfo' = @{ name = 'Codex'; version = '1' } }
    Test-That "today's client needs no greeting and gets whole results" {
        $a = Send-Messages @(
            @{ jsonrpc = '2.0'; id = 1; method = 'server/discover'; params = @{ _meta = $meta } },
            @{ jsonrpc = '2.0'; id = 2; method = 'tools/list'; params = @{ _meta = $meta } },
            @{ jsonrpc = '2.0'; id = 3; method = 'tools/call'; params = @{ _meta = $meta; name = 'check_files'; arguments = @{ paths = @($place); limit = 1 } } },
            @{ jsonrpc = '2.0'; id = 4; method = 'tools/call'; params = @{ _meta = $meta; name = 'judge_finding'; arguments = @{ n = 2; verdict = 'real'; hurry = 'soon'; reason = 'The check is off.' } } },
            @{ jsonrpc = '2.0'; id = 5; method = 'tools/call'; params = @{ _meta = $meta; name = 'explain_finding'; arguments = @{ n = 2 } } },
            @{ jsonrpc = '2.0'; id = 6; method = 'tools/call'; params = @{ _meta = $meta; name = 'list_findings'; arguments = @{ urgency = 'weak_spot' } } })
        $a.Count -eq 6 -and $a[0].result.supportedVersions[0] -eq '2026-07-28' -and $a[0].result.resultType -eq 'complete' -and $a[0].result.ttlMs -gt 0 -and $a[1].result.cacheScope -eq 'public' -and
        $a[2].result.structuredContent.findings.Count -eq 1 -and $a[2].result.structuredContent.more_findings -eq 1 -and -not $a[3].result.isError -and
        $a[4].result.structuredContent.opinion.by -eq 'Codex' -and $a[4].result.structuredContent.opinion.reason -eq 'The check is off.' -and
        $a[5].result.structuredContent.findings.Count -eq 1 -and $a[5].result.structuredContent.findings[0].n -eq 2
    }
    Test-That 'wrong messages get the agreed errors' {
        $old = $meta.Clone(); $old['io.modelcontextprotocol/protocolVersion'] = '2031-01-01'
        $a = Send-Messages @(
            'not json', '',
            @{ jsonrpc = '2.0'; id = 1; method = 'resources/list' },
            @{ jsonrpc = '2.0'; id = 2; method = 'tools/call'; params = @{ name = 'erase_disk' } },
            @{ jsonrpc = '2.0'; id = 3; method = 'tools/list'; params = @{ _meta = $old } },
            @{ jsonrpc = '2.0'; id = 4; method = 'tools/call'; params = @{ name = 'check_files'; arguments = @{ paths = @('Z:\nowhere') } } },
            @{ jsonrpc = '2.0'; id = 5; method = 'tools/call'; params = @{ name = 'explain_finding'; arguments = @{ n = 77 } } },
            @{ jsonrpc = '2.0'; id = 6; method = 'tools/call'; params = @{ name = 'list_findings'; arguments = @{ check = '..\..\web\notes' } } })
        $a.Count -eq 7 -and $a[0].error.code -eq -32700 -and $a[1].error.code -eq -32601 -and $a[2].error.code -eq -32602 -and $a[3].error.code -eq -32022 -and
        $a[3].error.data.supported[0] -eq '2026-07-28' -and $a[4].result.isError -and $a[5].result.isError -and $a[6].result.isError
    }
    Test-That 'what is kept has no whole key and only the last check-ups stay' {
        foreach ($i in 1..12) { [void](Invoke-Exe 'check clean') }
        $kept = @(Get-ChildItem "$base\local\WhiteCell\checks")
        $kept.Count -le 12 -and -not ($kept | Where-Object { [IO.File]::ReadAllText($_.FullName).Contains($key) })
    }
} finally { Remove-Item -LiteralPath $base -Recurse -Force }
Write-Host "$script:passed passed, $script:failed failed"
exit [int]($script:failed -gt 0)
