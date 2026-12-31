# Checks the parts of scripts\claude.ps1 that need no window, no network and no files.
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
Test-That 'settings keep only what is known' {
    $s = Read-Settings '{"mode":"code","models":{"code":"sonnet","api":"bad model\"; x","other":"opus"}}'
    $s.mode -eq 'code' -and $s.models.code -eq 'sonnet' -and $s.models.Count -eq 1 -and (Get-Model $s 'api') -eq 'claude-opus-5-6'
}
Test-That 'broken or empty settings are ignored' { (Read-Settings 'x{').mode -eq '' -and (Read-Settings '').mode -eq '' -and (Read-Settings '{"mode":"gpt"}').mode -eq '' }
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
    $v = Read-Verdicts (ConvertFrom-Json $answer) 'opus'
    $v.state -eq 'ok' -and $v.keys.Count -eq 1 -and $v.keys[0].n -eq 2 -and $v.summary -match 'Model: opus'
}
Test-That 'the printed line always has a list of keys' {
    (ConvertTo-Json -Compress -Depth 5 (Read-Verdicts (ConvertFrom-Json $answer) 'opus')) -match '"keys":\[\{' -and
    (ConvertTo-Json -Compress -Depth 5 (New-Blank 'cancelled' '')) -eq '{"state":"cancelled","summary":"","keys":[]}'
}
Test-That 'an answer with nothing usable is an error' { (Get-Error { Read-Verdicts (ConvertFrom-Json '{"summary":"x","keys":[]}') 'opus' }) -eq $Odd -and (Get-Error { Read-Verdicts $null 'opus' }) -eq $Odd }
Test-That 'what Claude Code prints is understood' {
    $r = @{ Code = 0; Error = ''; Text = "{`"is_error`":false,`"result`":`"`",`"structured_output`":$answer}" }
    (Read-ClaudeCode $r 'opus').keys[0].hurry -eq 'now'
}
Test-That 'Claude Code problems are explained' {
    (Get-Error { Read-ClaudeCode @{ Code = 1; Error = ''; Text = '{"is_error":true,"result":"Invalid OAuth token"}' } 'opus' }) -match 'Sign in' -and
    (Get-Error { Read-ClaudeCode @{ Code = 1; Error = ''; Text = '{"is_error":true,"result":"You hit your weekly limit"}' } 'opus' }) -match 'usage limit' -and
    (Get-Error { Read-ClaudeCode @{ Code = 1; Error = "error: unknown option '--safe-mode'"; Text = '' } 'opus' }) -match 'too old' -and
    (Get-Error { Read-ClaudeCode @{ Code = 1; Error = ''; Text = '' } 'opus' }) -match 'did not answer'
}
Test-That 'API problems are explained' {
    (Get-Failure @{ Status = 401; Text = '' }) -match 'not valid' -and (Get-Failure @{ Status = 529; Text = '' }) -match 'overloaded' -and
    (Get-Failure @{ Status = 400; Text = '{"error":{"message":"Your credit balance is too low"}}' }) -match 'credit' -and
    (Get-Failure @{ Status = 400; Text = '{"error":{"message":"bad thing"}}' }) -match 'bad thing'
}
Test-That 'arguments reach a program whole' { (Format-Argument 'a "b" c\') -eq '"a \"b\" c\\"' -and (Format-Argument '') -eq '""' }

Write-Host "$script:passed passed, $script:failed failed"
exit [int]($script:failed -gt 0)
