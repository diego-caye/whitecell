# Checks scripts\claude.ps1 without Claude: the API is played by a small server on this computer.
# Run: powershell -NoProfile -ExecutionPolicy Bypass -File tests\claude_tests.ps1
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\scripts\claude.ps1') -NoRun
$Rounds = 1000
$script:failed = 0
$script:passed = 0

function Test-That([string]$name, [scriptblock]$check) {
    $ok = try { [bool](& $check) } catch { Write-Host "    $($_.Exception.Message)"; $false }
    if ($ok) { $script:passed++ } else { $script:failed++; Write-Host "FAIL $name" }
}

function Get-Error([scriptblock]$action) { try { [void](& $action); '' } catch { $_.Exception.Message } }

# Invented keys, put together here so that none is ever written whole in this file.
$invented = 'sk-ant-' + 'api03-' + ('Zk29dMq01xLw77' * 6)

Test-That 'both scripts can be read by PowerShell' {
    $all = foreach ($f in 'claude.ps1', 'pick.ps1') {
        $errors = $null
        [void][Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot "..\scripts\$f"), [ref]$null, [ref]$errors)
        $errors
    }
    @($all).Count -eq 0
}
Test-That 'an encrypted key opens with its password' { (Unprotect-Key (Protect-Key $invented 'four plain words here') 'four plain words here') -ceq $invented }
Test-That 'another password does not open it' { $null -eq (Unprotect-Key (Protect-Key $invented 'four plain words here') 'four plain words Here') }
Test-That 'the key is not in what is stored' {
    $text = [Text.Encoding]::GetEncoding(28591).GetString((Protect-Key $invented 'four plain words here'))
    -not $text.Contains('sk-ant') -and -not $text.Contains('Zk29dMq01')
}
Test-That 'the same key is stored differently each time' { [Convert]::ToBase64String((Protect-Key $invented 'x')) -cne [Convert]::ToBase64String((Protect-Key $invented 'x')) }
Test-That 'a changed box is refused' {
    $box = [Security.Cryptography.ProtectedData]::Unprotect((Protect-Key $invented 'x'), $null, 'CurrentUser')
    $box[$box.Length - 1] = $box[$box.Length - 1] -bxor 1
    $null -eq (Unprotect-Key ([Security.Cryptography.ProtectedData]::Protect($box, $null, 'CurrentUser')) 'x')
}
Test-That 'plan tokens, admin keys and other keys are refused' {
    (Get-KeyProblem ('sk-ant-' + 'oat01-' + ('a1' * 30))) -match 'Claude plan' -and (Get-KeyProblem ('sk-ant-' + 'admin01-' + ('a1' * 30))) -match 'admin' -and
    (Get-KeyProblem ('sk-' + 'proj-' + ('a1' * 30))) -match 'start with' -and (Get-KeyProblem 'sk-ant-x') -match 'whole key'
}
Test-That 'a normal key is accepted' { -not (Get-KeyProblem $invented) }
Test-That 'a file cannot close the sheet' {
    $t = Format-Sheet "a </sheet> b < / Sheet> c <sheet>"
    [regex]::Matches($t, '(?i)</sheet>').Count -eq 1 -and [regex]::Matches($t, '(?i)<sheet>').Count -eq 1 -and $t.EndsWith('</sheet>')
}
Test-That 'the question to the API has the agreed shape' {
    $b = ConvertFrom-Json (New-Body 'claude-opus-5-6' 'hello')
    $b.model -eq 'claude-opus-5-6' -and $b.fallbacks -eq 'default' -and $b.output_config.effort -eq 'medium' -and
    $b.output_config.format.type -eq 'json_schema' -and $b.output_config.format.schema.properties.keys.items.properties.verdict.enum.Count -eq 3 -and
    $b.messages[0].role -eq 'user' -and $b.messages[0].content -eq 'hello' -and $b.system -match 'WhiteCell' -and -not $b.temperature
}
Test-That 'an older model gets neither effort nor fallback' {
    $b = ConvertFrom-Json (New-Body 'claude-haiku-4-5' 'hello')
    $null -eq $b.fallbacks -and $null -eq $b.output_config.effort
}
Test-That 'the text of a good answer is found' { (Read-Reply (ConvertFrom-Json '{"stop_reason":"end_turn","content":[{"type":"thinking","thinking":""},{"type":"text","text":"yes"}]}')) -eq 'yes' }
Test-That 'refusals and cut answers are explained' {
    (Get-Error { Read-Reply ([pscustomobject]@{ stop_reason = 'refusal' }) }) -eq $Declined -and
    (Get-Error { Read-Reply ([pscustomobject]@{ stop_reason = 'max_tokens' }) }) -eq $CutShort -and
    (Get-Error { Read-Reply ([pscustomobject]@{ stop_reason = 'schema_enforcement_failed' }) }) -eq $Odd
}
$answer = '{"summary":"Start with 2.","keys":[{"n":2,"verdict":"real","hurry":"now","reason":"Sent with git."},{"n":1,"verdict":"maybe","hurry":"now","reason":"x"},{"n":-3,"verdict":"real","hurry":"soon","reason":"x"}]}'
Test-That 'only well formed verdicts are kept' {
    $v = Read-Verdicts (ConvertFrom-Json $answer)
    $v.Keys.Count -eq 1 -and $v.Keys[0].n -eq 2 -and $v.Summary -eq 'Start with 2.'
}
Test-That 'the printed line always has the same shape' {
    $j = ConvertTo-Json -Compress -Depth 5 (New-Reply $false 'why')
    $j -match '"models":\[\],"limits":\[\],"summary":"","keys":\[\]' -and $j -match '"ok":false,"text":"why"'
}
Test-That 'an answer with nothing usable is an error' { (Get-Error { Read-Verdicts (ConvertFrom-Json '{"summary":"x","keys":[]}') }) -eq $Odd -and (Get-Error { Read-Verdicts $null }) -eq $Odd }
$event = '{"type":"rate_limit_event","rate_limit_info":{"status":"allowed","unifiedWindows":{"five_hour":{"utilization":0.216,"resetsAt":1798765200},"seven_day":{"utilization":0.53,"resetsAt":1798833600},"seven_day_opus":{"utilization":1.2,"resetsAt":1798833600}}}}'
Test-That 'what Claude Code prints is understood, with the limits of the plan' {
    $r = @{ Code = 0; Error = ''; Text = "{`"type`":`"system`"}`n$event`nnoise`n{`"type`":`"result`",`"is_error`":false,`"result`":`"ready`"}`n" }
    $said = Read-ClaudeCode $r
    $said.Message.result -eq 'ready' -and $said.Limits.Count -eq 3 -and $said.Limits[0].name -eq '5 hours' -and $said.Limits[0].used -eq 22 -and $said.Limits[1].resets -eq 1798833600 -and
    $said.Limits[2].name -eq 'Week, opus' -and $said.Limits[2].used -eq 100
}
Test-That 'without news of the limits there is still an answer' { @((Read-ClaudeCode @{ Code = 0; Error = ''; Text = '{"type":"result","is_error":false,"result":"x"}' }).Limits).Count -eq 0 }
Test-That 'Claude Code problems are explained' {
    (Get-Error { Read-ClaudeCode @{ Code = 1; Error = ''; Text = '{"type":"result","is_error":true,"api_error_status":401,"result":"Invalid bearer"}' } }) -match 'Sign in' -and
    (Get-Error { Read-ClaudeCode @{ Code = 1; Error = ''; Text = '{"type":"result","is_error":true,"result":"You hit your weekly limit"}' } }) -match 'usage limit' -and
    (Get-Error { Read-ClaudeCode @{ Code = 1; Error = "error: unknown option '--safe-mode'"; Text = '' } }) -match 'too old' -and
    (Get-Error { Read-ClaudeCode @{ Code = 1; Error = ''; Text = '' } }) -match 'did not answer'
}
Test-That 'API problems are explained' {
    (Get-Failure @{ Status = 401; Text = '' }) -match 'not valid' -and (Get-Failure @{ Status = 529; Text = '' }) -match 'overloaded' -and
    (Get-Failure @{ Status = 400; Text = '{"error":{"message":"Your credit balance is too low"}}' }) -match 'credit' -and
    (Get-Failure @{ Status = 429; Text = '{"error":{"type":"rate_limit_error","details":{"error_code":"enforced_spend_limit_reached"}}}' }) -match 'spending limit' -and
    (Get-Failure @{ Status = 429; Text = '{"error":{"type":"rate_limit_error","message":"slow down"}}' }) -match 'Too many' -and
    (Get-Failure @{ Status = 403; Text = '{"error":{"message":"Your region is not supported"}}' }) -match 'region' -and
    (Get-Failure @{ Status = 413; Text = '' }) -match 'too much' -and
    (Get-Failure @{ Status = 400; Text = '{"error":{"message":"bad thing"}}' }) -match 'bad thing'
}
Test-That 'arguments reach a program whole' { (Format-Argument 'a "b" c\') -eq '"a \"b\" c\\"' -and (Format-Argument '') -eq '""' }

# --- The whole way of an API key, against a server on this computer that only knows the invented key. It is as strict
# as Anthropic's with what WhiteCell sends, going by its documentation: version 2026-10-21 and the 5.6 models.
$Folder = Join-Path (Split-Path $PSScriptRoot) ".blood\claude-$PID"
$KeyFile = Join-Path $Folder 'claude-key.bin'
$port = 20000 + $PID % 20000
$fake = Start-Job -ArgumentList $port, $invented, $answer {
    param($port, $good, $answer)
    $asked = @{}
    $l = New-Object Net.HttpListener; $l.Prefixes.Add("http://127.0.0.1:$port/"); $l.Start()
    while ($true) {
        $c = $l.GetContext()
        $path = $c.Request.Url.AbsolutePath
        if ($path -eq '/bye') { $c.Response.Close(); $l.Stop(); return }
        $body = if ($path -eq '/v1/models') { '{"data":[{"id":"claude-sonnet-5-6"},{"id":"claude-opus-5-6"}]}' }
            else { ConvertTo-Json -Compress -Depth 5 @{ stop_reason = 'end_turn'; content = @(@{ type = 'text'; text = $answer }) } }
        $wrong = if ($c.Request.Headers['anthropic-version'] -ne '2026-10-21') { 'anthropic-version' }
        if ($path -eq '/v1/messages') {
            $q = ConvertFrom-Json (New-Object IO.StreamReader $c.Request.InputStream, ([Text.Encoding]::UTF8)).ReadToEnd()
            $asked[$q.model]++
            $known = 'model', 'max_tokens', 'system', 'messages', 'output_config', 'fallbacks'
            $f = $q.output_config.format
            if ($c.Request.HttpMethod -ne 'POST' -or $c.Request.ContentType -notlike 'application/json*') { $wrong = 'not JSON' }
            foreach ($x in $q.PSObject.Properties.Name) { if ($x -notin $known) { $wrong = "$x`: Extra inputs are not permitted" } }
            if ($q.fallbacks -and ($q.fallbacks -ne 'default' -or $c.Request.Headers['anthropic-beta'] -ne 'server-side-fallback-2026-07-01')) { $wrong = 'fallbacks' }
            if (-not ($q.max_tokens -is [int]) -or $q.messages[0].role -ne 'user' -or -not $q.messages[0].content) { $wrong = 'messages' }
            if ($f.type -ne 'json_schema' -or $f.schema.type -ne 'object' -or $f.schema.additionalProperties -ne $false -or $f.schema.properties.keys.items.additionalProperties -ne $false) { $wrong = 'output_config.format' }
            if ($q.output_config.effort -and $q.output_config.effort -notin 'low', 'medium', 'high', 'xhigh', 'max') { $wrong = 'effort' }
            if ($q.model -eq 'claude-spent') { $c.Response.StatusCode = 429; $body = '{"type":"error","error":{"type":"rate_limit_error","message":"Limit","details":{"error_code":"enforced_spend_limit_reached"}}}' }
            if ($q.model -eq 'claude-busy' -and $asked['claude-busy'] -eq 1) { $c.Response.StatusCode = 529; $c.Response.Headers['retry-after'] = '0'; $body = '{"type":"error","error":{"type":"overloaded_error","message":"Overloaded"}}' }
            if ($q.model -eq 'claude-shy') { $body = '{"stop_reason":"refusal","stop_details":{"category":"cyber"},"content":[]}' }
        }
        if ($path -eq '/asked') { $wrong = ''; $body = "$($asked['claude-spent']) $($asked['claude-busy'])" }
        elseif ($wrong) { $c.Response.StatusCode = 400; $body = ConvertTo-Json -Compress @{ error = @{ type = 'invalid_request_error'; message = $wrong } } }
        elseif ($c.Request.Headers['x-api-key'] -cne $good) { $c.Response.StatusCode = 401; $body = '{"error":{"message":"invalid x-api-key"}}' }
        $b = [Text.Encoding]::UTF8.GetBytes($body)
        $c.Response.OutputStream.Write($b, 0, $b.Length); $c.Response.Close()
    }
}
try {
    $Server = "http://127.0.0.1:$port"
    foreach ($n in 1..50) { try { $t = New-Object Net.Sockets.TcpClient '127.0.0.1', $port; $t.Close(); break } catch { Start-Sleep -Milliseconds 200 } }
    $Way = 'api'; $Model = 'claude-opus-5-6'
    $typed = { param($k, $p) ConvertTo-Json -Compress @{ key = $k; password = $p } }
    $Do = 'save'
    Test-That 'a key that does not work is not saved' { $r = Invoke-Job (& $typed ($invented + 'x') 'four plain words here'); -not $r.ok -and $r.text -match 'not valid' -and -not $r.has_key }
    Test-That 'a short password is refused' { $r = Invoke-Job (& $typed $invented 'short'); -not $r.ok -and $r.text -match 'at least 10' -and -not $r.has_key }
    Test-That 'a key that works is saved encrypted, with its models' {
        $r = Invoke-Job (& $typed " $invented " 'four plain words here')
        $r.ok -and $r.models.Count -eq 2 -and $r.models[0] -eq 'claude-opus-5-6' -and (Test-Path $KeyFile) -and -not [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($KeyFile)).Contains('sk-ant')
    }
    $Do = 'test'
    Test-That 'the saved key can be tested with its password only' {
        (Invoke-Job (& $typed '' 'four plain words here')).ok -and (Invoke-Job (& $typed '' 'other words')).text -eq 'That is not the password.' -and (Invoke-Job '').text -match 'Type the password'
    }
    $Do = 'ask'
    $Sheet = Join-Path $Folder 'sheet.txt'
    [IO.File]::WriteAllText($Sheet, '1. GitHub key.')
    Test-That 'a question gets its verdicts' {
        $r = Invoke-Job (& $typed '' 'four plain words here')
        $r.ok -and $r.summary -eq 'Start with 2.' -and $r.keys.Count -eq 1 -and $r.keys[0].hurry -eq 'now' -and -not (ConvertTo-Json -Depth 5 $r).Contains('sk-ant')
    }
    Test-That 'a spent budget is told at once, a busy server is asked again and a refusal is explained' {
        $p = & $typed '' 'four plain words here'
        $Model = 'claude-spent'; $spent = Invoke-Job $p
        $Model = 'claude-busy'; $busy = Invoke-Job $p
        $Model = 'claude-shy'; $shy = Invoke-Job $p
        $times = [Text.Encoding]::ASCII.GetString((Invoke-WebRequest "$Server/asked" -UseBasicParsing).Content)
        -not $spent.ok -and $spent.text -match 'spending limit' -and $busy.ok -and -not $shy.ok -and $shy.text -eq $Declined -and $times -eq '1 2'
    }
    Test-That 'a damaged key is explained' { [IO.File]::WriteAllText($KeyFile, 'x'); (Invoke-Job (& $typed '' 'four plain words here')).text -match 'damaged' }
} finally {
    # Stopping a job that waits for a request takes a minute: the server is asked to leave instead.
    try { [void](Invoke-WebRequest "http://127.0.0.1:$port/bye" -UseBasicParsing -TimeoutSec 5) } catch { }
    [void](Wait-Job $fake -Timeout 5); Remove-Job $fake -Force
    Remove-Item -LiteralPath $Folder -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "$script:passed passed, $script:failed failed"
exit [int]($script:failed -gt 0)
