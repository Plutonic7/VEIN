# Checks a thread's way from a worktree to a push, and that nothing unsaved gets deleted.
#
# Uses a repository, a remote and a server of its own, all in a temporary folder.
param([string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'))
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-worktree-" + [Guid]::NewGuid().ToString('N'))
$repo = Join-Path $root 'code'
$bare = Join-Path $root 'code.git'
$before = $env:VEIN_HOME
$env:VEIN_HOME = Join-Path $root 'home'

# Runs a program and gives back its exit code and all that it printed.
function Invoke-Program([string]$File, [string]$Line) {
    $start = New-Object Diagnostics.ProcessStartInfo $File, $Line
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($start)
    $said = $p.StandardError.ReadToEndAsync()
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()
    [pscustomobject]@{ Code = $p.ExitCode; Text = ($out + $said.Result).Trim() }
}
# Runs vein and checks its exit code.
function Vein([int]$Code, [string]$Line) {
    $r = Invoke-Program $Vein $Line
    if ($r.Code -ne $Code) { throw "vein $Line ended with $($r.Code) instead of ${Code}: $($r.Text)" }
    $r.Text
}
function Git([string]$Dir, [string]$Line) {
    $r = Invoke-Program 'git' "-C `"$Dir`" $Line"
    if ($r.Code -ne 0) { throw "git ${Line}: $($r.Text)" }
    $r.Text
}
function Check([bool]$Ok, [string]$What) { if (-not $Ok) { throw $What } }

# Starts a thread in a new worktree. Its program ends at once unless $Program says otherwise.
function New-Thread([string]$Name, [string]$Program = 'cmd.exe /d /c exit') {
    $id = Vein 0 "run --worktree $Name --cwd `"$repo`" $Program"
    if ($Program -match 'exit$') { Vein 0 "wait $id --for exited --timeout 15" | Out-Null }
    $id
}
function Test-Thread([string]$Id) { (Vein 0 'ls') -match "(?m)^$Id " }

$code = 1
try {
    New-Item -ItemType Directory $repo, $bare | Out-Null
    Git $bare 'init -q --bare -b main' | Out-Null
    Git $repo 'init -q -b main' | Out-Null
    Git $repo 'config user.name Test' | Out-Null
    Git $repo 'config user.email test@example.invalid' | Out-Null
    Git $repo 'config commit.gpgsign false' | Out-Null
    Git $repo "remote add origin `"$bare`"" | Out-Null
    Set-Content -Encoding ascii (Join-Path $repo 'a.txt') 'one'
    Git $repo 'add -A' | Out-Null
    Git $repo 'commit -q -m first' | Out-Null
    $trees = Join-Path $env:VEIN_HOME 'worktrees\code'

    $a = New-Thread fix
    $fix = Join-Path $trees 'fix'
    Set-Content -Encoding ascii (Join-Path $fix 'new.txt') 'new'
    $seen = (Vein 0 "diff $a --json" | ConvertFrom-Json).snapshot
    Add-Content -Encoding ascii (Join-Path $fix 'new.txt') 'more'
    Check ((Vein 3 "commit $a -m try --snapshot $seen") -match 'changed') 'an old snapshot was not explained'
    Check ((Vein 3 "rm $a") -match '1 file') 'rm did not say what would be lost'
    Check ((Test-Path (Join-Path $fix 'new.txt')) -and (Test-Thread $a)) 'rm deleted unsaved work'
    Set-Content -Encoding ascii (Join-Path $fix 'a.txt') 'two'
    $seen = Vein 0 "diff $a new.txt"
    Check ($seen -match '\+more' -and $seen -notmatch 'a\.txt') "diff did not show just one file: $seen"
    $seen = Vein 1 "diff $a .\new.txt gone.txt"
    Check ($seen -match '\+more' -and $seen -match 'nothing has changed in gone\.txt') "diff did not say which file has not changed: $seen"
    Vein 0 "commit $a -m `"Add new`"" | Out-Null
    Check ((Vein 0 "push $a") -match 'vein/fix') 'push did not name the branch'
    Check ((Git $bare 'log -1 --format=%s vein/fix') -eq 'Add new') 'the commit did not arrive'
    Vein 0 "rm $a" | Out-Null
    Check (-not (Test-Path $fix) -and -not (Test-Thread $a)) 'rm left something behind'
    Check ((Git $repo 'branch --list vein/fix') -match 'vein/fix') 'rm deleted the branch'

    $b = New-Thread two
    Set-Content -Encoding ascii (Join-Path $trees 'two\a.txt') 'unsaved'
    Vein 0 "rm $b --keep" | Out-Null
    Check ((Test-Path (Join-Path $trees 'two\a.txt')) -and -not (Test-Thread $b)) 'rm --keep did the wrong thing'

    $c = New-Thread three
    Set-Content -Encoding ascii (Join-Path $trees 'three\a.txt') 'unsaved'
    $guest = Vein 0 "run --cwd `"$(Join-Path $trees 'three')`" cmd.exe"
    Check ((Vein 1 "rm $c --force") -match $guest) 'rm deleted the folder of a running thread'
    Check (Test-Path (Join-Path $trees 'three\a.txt')) 'rm deleted files of a running thread'
    Vein 1 "rm $guest" | Out-Null
    Vein 0 "kill $guest" | Out-Null
    Vein 0 "wait $guest --for exited --timeout 15" | Out-Null
    Vein 0 "rm $c --force" | Out-Null
    Check (-not (Test-Path (Join-Path $trees 'three'))) 'rm --force left the folder'

    # Several that want the same name at once each get a worktree of their own.
    $starts = 1..4 | ForEach-Object {
        $s = New-Object Diagnostics.ProcessStartInfo $Vein, "run --worktree same --cwd `"$repo`" cmd.exe /d /c exit"
        $s.UseShellExecute = $false
        $s.CreateNoWindow = $true
        $s.RedirectStandardOutput = $true
        $s.RedirectStandardError = $true
        [Diagnostics.Process]::Start($s)
    }
    foreach ($p in $starts) {
        $said = $p.StandardOutput.ReadToEnd() + $p.StandardError.ReadToEnd()
        $p.WaitForExit()
        Check ($p.ExitCode -eq 0) "one of several starts at once failed: $said"
    }
    Check (@(Get-ChildItem $trees -Filter 'same*').Count -eq 4) 'several starts at once did not get a worktree each'

    # A file that git cannot read does not keep the others from being seen and committed.
    $e = New-Thread locked
    $locked = Join-Path $trees 'locked'
    Set-Content -Encoding ascii (Join-Path $locked 'a.txt') 'half written'
    Set-Content -Encoding ascii (Join-Path $locked 'b.txt') 'done'
    $lock = [IO.File]::Open((Join-Path $locked 'a.txt'), 'Open', 'ReadWrite', 'None')
    try {
        $seen = Vein 0 "diff $e --json" | ConvertFrom-Json
        Check (($seen.files | Where-Object path -eq 'a.txt').left_out -match 'denied') 'the review did not say why a file is left out'
        Check (($seen.files | Where-Object path -eq 'b.txt').added -eq 1) 'the review did not show the other file'
        Check ((Vein 0 "commit $e -m locked --snapshot $($seen.snapshot)") -match 'left out a.txt') 'commit did not say what it left out'
    } finally { $lock.Close() }
    Check ((Git $locked 'show --format= --name-only HEAD') -eq 'b.txt') 'the commit does not have what was shown'
    Check ((Vein 3 "rm $e") -match '1 file') 'rm forgot the file that was left out'

    # Ignored files that the project names go with a worktree, and come to an end with it. The values are made up.
    Set-Content -Encoding ascii (Join-Path $repo '.gitignore') '.env*', '.worktreeinclude'
    Git $repo 'add .gitignore' | Out-Null
    Git $repo 'commit -q -m ignore' | Out-Null
    Set-Content -Encoding ascii (Join-Path $repo '.env') 'TOKEN=made-up-value'
    Set-Content -Encoding ascii (Join-Path $repo '.env.local') 'OTHER=made-up-value'
    Set-Content -Encoding ascii (Join-Path $repo '.worktreeinclude') '/.env'
    $said = Vein 0 "run --worktree keys --cwd `"$repo`" cmd.exe /d /c exit"
    Check ($said -match '(?m)^t\d+\r?$' -and $said -match 'copied 1 ignored file into the worktree: \.env' -and $said -notmatch 'made-up') "run did not say what it copied: $said"
    $f = [regex]::Match($said, '(?m)^t\d+').Value
    Vein 0 "wait $f --for exited --timeout 15" | Out-Null
    $keys = Join-Path $trees 'keys'
    Check ((Get-Content (Join-Path $keys '.env')) -eq 'TOKEN=made-up-value' -and -not (Test-Path (Join-Path $keys '.env.local'))) 'the wrong files were copied'
    Check (-not (Git $keys 'status --porcelain')) 'git shows a copy as new'
    Set-Content -Encoding ascii (Join-Path $keys '.env') 'TOKEN=another-made-up'
    $said = Vein 3 "rm $f"
    Check ($said -match 'changes in \.env' -and $said -notmatch 'made-up' -and (Test-Path (Join-Path $keys '.env'))) "rm did not name the copy that was changed: $said"
    Set-Content -Encoding ascii (Join-Path $keys '.env') 'TOKEN=made-up-value'
    Vein 0 "rm $f" | Out-Null
    Check (@(Get-ChildItem $trees -Filter 'keys*').Count -eq 0) 'rm left a copy or the list of them behind'
    Check (-not (Get-ChildItem $env:VEIN_HOME -Recurse -File | Select-String -SimpleMatch 'made-up-value')) 'a value is in a file of Vein'
    # A changed copy is asked about also if the commit writes its folder in small letters and the disk in capitals.
    New-Item -ItemType Directory (Join-Path $repo 'web') | Out-Null
    Set-Content -Encoding ascii (Join-Path $repo 'web\page.txt') 'page'
    Git $repo 'add web' | Out-Null
    Git $repo 'commit -q -m web' | Out-Null
    Rename-Item (Join-Path $repo 'web') 'web-aside'
    Rename-Item (Join-Path $repo 'web-aside') 'WEB'
    Set-Content -Encoding ascii (Join-Path $repo 'WEB\.env') 'TOKEN=made-up-value'
    Set-Content -Encoding ascii (Join-Path $repo '.worktreeinclude') '**/.env'
    $h = [regex]::Match((Vein 0 "run --worktree case --cwd `"$repo`" cmd.exe /d /c exit"), '(?m)^t\d+').Value
    Vein 0 "wait $h --for exited --timeout 15" | Out-Null
    $case = Join-Path $trees 'case'
    Set-Content -Encoding ascii (Join-Path $case 'web\.env') 'TOKEN=another-made-up'
    $said = Vein 3 "rm $h"
    Check ($said -match '(?i)changes in web/\.env' -and (Test-Path (Join-Path $case 'web\.env'))) "rm did not ask about a copy in a folder that is written differently: $said"

    # The list of a worktree that was removed with git goes with the next start.
    Check (Test-Path "$case.copied.json") 'there is no list of the copies'
    Vein 0 "rm $h --keep" | Out-Null
    Git $repo "worktree remove --force `"$case`"" | Out-Null
    $h = [regex]::Match((Vein 0 "run --worktree after --cwd `"$repo`" cmd.exe /d /c exit"), '(?m)^t\d+').Value
    Check (-not (Test-Path "$case.copied.json")) 'the list of a worktree that is gone stayed'
    Vein 0 "wait $h --for exited --timeout 15" | Out-Null
    Vein 0 "rm $h --force" | Out-Null
    # Without that file nothing is copied or said from here on.
    Remove-Item (Join-Path $repo '.worktreeinclude')

    # A preset gives its program variables, and nobody else hears their values. Those of Windows come from whoever starts it.
    $fixed = 'made-up-fixed'
    $taken = 'made-up-taken'
    $preset = @{ name = 'Env check'; program = 'cmd.exe'; own_tree = $true
        args = @('/d', '/c', 'set MODE> got.txt& set FROM>> got.txt& echo done& ping -n 4 127.0.0.1 > nul')
        vars = @(@{ name = 'MODE'; value = $fixed }, @{ name = 'FROM'; value = '%SMOKE_SOURCE%' }) }
    [IO.File]::WriteAllText((Join-Path $env:VEIN_HOME 'presets.json'), (@{ presets = @($preset) } | ConvertTo-Json -Depth 5))
    $said = Vein 1 "run --as env-check --cwd `"$repo`""
    Check ($said -match 'FROM' -and $said -match 'SMOKE_SOURCE' -and $said -notmatch 'made-up') "a variable that is missing was not explained: $said"
    Check (@(Get-ChildItem $trees -Filter 'env-check*').Count -eq 0) 'a refused start left a worktree'
    $env:SMOKE_SOURCE = $taken
    $events = New-Object Diagnostics.ProcessStartInfo $Vein, 'events'
    $events.UseShellExecute = $false
    $events.CreateNoWindow = $true
    $events.RedirectStandardOutput = $true
    $watch = [Diagnostics.Process]::Start($events)
    $heard = $watch.StandardOutput.ReadToEndAsync()
    try {
        $g = Vein 0 "run --as env-check --cwd `"$repo`""
        $lines = @(Get-CimInstance Win32_Process | ForEach-Object { "$($_.CommandLine)" })
        Check (@($lines -match 'got\.txt').Count -gt 0 -and @($lines -match $fixed).Count -eq 0 -and @($lines -match $taken).Count -eq 0) 'a value is on a command line'
        $said = (Vein 0 'ls') + (Vein 0 'ls --json')
        Vein 0 "wait $g --for exited --timeout 20" | Out-Null
        $said += Vein 0 "read $g"
    } finally { if (-not $watch.HasExited) { $watch.Kill() }; Remove-Item Env:SMOKE_SOURCE }
    $got = Get-Content -Raw (Join-Path $trees 'env-check\got.txt')
    Check ($got -match "MODE=$fixed" -and $got -match "FROM=$taken") "the program did not get its variables: $got"
    Check (($said + $heard.Result) -match 'Env check' -and ($said + $heard.Result) -notmatch 'made-up') 'Vein told a value'
    $files = @(Get-ChildItem $env:VEIN_HOME -Recurse -File | Where-Object { $_.Name -ne 'presets.json' -and $_.Name -ne 'got.txt' } | Select-String -SimpleMatch 'made-up')
    Check ($files.Count -eq 0) "a value is in a file of Vein: $($files | ForEach-Object Path)"
    Vein 0 "rm $g --force" | Out-Null

    # A program outside Vein that has a folder open keeps Windows from deleting it.
    $d = New-Thread four
    $four = Join-Path $trees 'four'
    $holder = Start-Process -PassThru -WindowStyle Hidden -WorkingDirectory $four ping.exe '-n 60 127.0.0.1'
    try {
        Check ((Vein 0 "rm $d") -match 'four') 'rm did not name the folder that is left'
        Check (-not (Test-Thread $d)) 'the thread should be gone'
    } finally { Stop-Process -Id $holder.Id }

    Check ((Vein 1 'run --worktree five --cwd "C:\Windows" cmd.exe') -match 'git repository') 'a folder without git was not explained'
    Write-Output 'ok: worktree, copies of ignored files, starts at once, a preset with variables, diff, commit, push and rm'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
} finally {
    $ErrorActionPreference = 'Continue'
    if (Test-Path (Join-Path $env:VEIN_HOME 'server.json')) { Invoke-Program $Vein 'server stop --force' | Out-Null }
    $env:VEIN_HOME = $before
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
