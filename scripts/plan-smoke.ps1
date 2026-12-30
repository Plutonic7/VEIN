# Checks a plan from the outside: a lead, two helpers that are only shells, and one wait that is woken once.
#
# Uses a server of its own in a temporary folder, and leaves nothing running.
param([string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'))
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-plan-" + [Guid]::NewGuid().ToString('N'))
$before = $env:VEIN_HOME, $env:VEIN_THREAD
$env:VEIN_HOME = Join-Path $root 'home'
$env:VEIN_THREAD = ''

# Starts vein as the thread $As, or as nobody.
function Begin([string]$As, [string]$Line) {
    $start = New-Object Diagnostics.ProcessStartInfo $Vein, $Line
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.EnvironmentVariables['VEIN_THREAD'] = $As
    [Diagnostics.Process]::Start($start)
}
# Waits for it to end, checks its exit code and gives back all that it printed.
function Finish($P, [int]$Code, [string]$Line) {
    $said = $P.StandardError.ReadToEndAsync()
    $text = $P.StandardOutput.ReadToEndAsync()
    if (-not $P.WaitForExit(20000)) { $P.Kill(); throw "vein $Line did not end" }
    $all = ($text.Result + $said.Result).Trim() -replace "`r", ''
    if ($P.ExitCode -ne $Code) { throw "vein $Line ended with $($P.ExitCode) instead of ${Code}: $all" }
    $all
}
function Vein([int]$Code, [string]$As, [string]$Line, [string]$Text = '') {
    $p = Begin $As $Line
    if ($Text) { $p.StandardInput.Write($Text) }
    $p.StandardInput.Close()
    Finish $p $Code $Line
}
function Check([bool]$Ok, [string]$What) { if (-not $Ok) { throw $What } }

$code = 1
try {
    New-Item -ItemType Directory $root | Out-Null
    $shell = "run --cwd `"$root`" --name"
    $lead = Vein 0 '' "$shell lead cmd.exe /d /q /k"
    $one = Vein 0 $lead "$shell one cmd.exe /d /q /k"
    $two = Vein 0 $lead "$shell two cmd.exe /d /q /k"
    Check ((Vein 0 '' 'guide') -match 'vein plan wait') 'the guide says nothing about waiting'

    Check ((Vein 1 $one 'plan') -match 'has no plan') 'a plan was there before one was set'
    Check ((Vein 2 '' 'plan') -match '--lead ID') 'a plan of nobody was asked for'
    Check ((Vein 2 $lead 'plan set' "a: x`n`nb after c: y`n") -match 'line 3: b waits for c') 'a wrong plan was not explained'
    Check ((Vein 2 $lead 'plan set' "# nothing`n") -match 'no task') 'an empty plan was taken'
    $text = "login: Fix the login`r`ntests: Write tests for it`r`n`r`n# at the end`r`nreview after login tests: Review both`r`n"
    $file = Join-Path $root 'plan.txt'
    Set-Content -Encoding utf8 $file $text
    Check ((Vein 0 $lead "plan set `"$file`"") -eq "login: Fix the login`ntests: Write tests for it") 'set did not print what can be begun'

    # One wait for two tasks, in the background, and one for the first of them.
    $both = Begin $lead 'plan wait login tests'
    $any = Begin $lead 'plan wait login tests --any'
    Check ((Vein 1 $one 'plan start review') -match 'review waits for login, tests') 'a task that waits was begun'
    Vein 0 $one 'plan start login' | Out-Null
    Vein 0 $lead "plan start tests --by $two" | Out-Null
    $seen = Vein 0 $two 'plan show'
    Check ($seen -match "^$lead leads, 0 of 3 done" -and $seen -match "login +working +Fix the login \($one\)" -and $seen -match "tests +working .*\($two\)" -and $seen -match 'review +waiting .*after login, tests') "the plan is not right: $seen"

    # The helper itself says that it is done, from inside its own terminal.
    Vein 0 $lead "send $one `"\`"$Vein\`" plan done login \`"All green\`"`"" | Out-Null
    Check ((Finish $any 0 'plan wait --any') -eq 'login: done. All green') 'the first task did not end the wait for any'
    Start-Sleep -Milliseconds 300
    Check (-not $both.HasExited) 'the wait for two tasks ended after one'
    Check ((Vein 0 $two 'plan done tests "- 12 tests"') -eq 'review: Review both') 'done did not print what can be begun now'
    Check ((Finish $both 0 'plan wait') -eq "login: done. All green`ntests: done. - 12 tests") 'the wait did not tell both results'

    # An agent that ends takes its task with it, and what waits for that can never begin.
    Vein 0 $lead 'plan set' "$text`npublish after review: Publish it" | Out-Null
    Vein 0 $lead "plan start review --by $two" | Out-Null
    Check ((Vein 124 $lead 'plan wait --timeout 1') -match 'login: done') 'the wait did not give up'
    $last = Begin $lead 'plan wait review publish'
    Vein 0 '' "kill $two" | Out-Null
    $seen = Finish $last 1 'plan wait review publish'
    Check ($seen -eq "review: failed. its agent ended before it was done`npublish: can never begin, because review failed") "the end of the agent was not told: $seen"
    Check ((Vein 1 $lead "plan start review --by $two") -match 'has ended') 'an agent that has ended was given a task'
    Vein 0 $lead 'plan start review' | Out-Null
    Vein 0 $lead 'plan fail review "Not good enough"' | Out-Null
    Check ((Vein 0 $lead 'plan --json') -match '"state":"Failed","result":"Not good enough"') 'the reason is not in the JSON'

    # Taking a task out, and dropping all of it.
    Vein 0 $lead 'plan set' "$text`npublish after login: Publish it" | Out-Null
    $last = Begin $lead 'plan wait publish'
    Check ((Vein 1 $one 'plan drop') -match 'no plan of its own') 'a helper dropped the plan of its lead'
    Vein 0 $lead 'plan drop' | Out-Null
    Check ((Finish $last 1 'plan wait publish') -match 'was dropped') 'the wait did not end with the plan'
    Check ((Vein 1 $lead 'plan') -match 'has no plan') 'the plan is still there'
    Write-Output 'ok: plan set, show, start, done, fail, wait and drop, and guide'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
} finally {
    $ErrorActionPreference = 'Continue'
    if (Test-Path (Join-Path $env:VEIN_HOME 'server.json')) { try { Vein 0 '' 'server stop --force' | Out-Null } catch { Write-Output "$_" } }
    $env:VEIN_HOME, $env:VEIN_THREAD = $before
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
