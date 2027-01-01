# Checks a team from the outside: a leader, its proposal, members with worktrees, and what each may do.
#
# The agents are batch files that write down their arguments and stay open, and `PATH` has no others. One that is
# told "ask" shows a question like that of Claude Code. Uses repositories and a server of its own in a temporary
# folder, and leaves nothing running and nothing behind.
param([string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'))
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-team-" + [Guid]::NewGuid().ToString('N'))
$bin = Join-Path $root 'bin'
$broken = Join-Path $root 'broken'
$repo = Join-Path $root 'shop'
$plain = Join-Path $root 'plain'
$before = $env:VEIN_HOME, $env:VEIN_THREAD, $env:PATH
$git = Split-Path (Get-Command git.exe).Source
$env:VEIN_HOME = Join-Path $root 'home'
$env:VEIN_THREAD = ''
$env:PATH = "$bin;$git;$env:SystemRoot\System32;$env:SystemRoot"

# Starts a program as the thread $As, or as nobody.
function Begin([string]$As, [string]$Line, [string]$File = $Vein) {
    $start = New-Object Diagnostics.ProcessStartInfo $File, $Line
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.EnvironmentVariables['VEIN_THREAD'] = $As
    [Diagnostics.Process]::Start($start)
}
# Waits for it to end, and gives back its exit code and all that it printed.
function Complete($P, [string]$Line) {
    $said = $P.StandardError.ReadToEndAsync()
    $text = $P.StandardOutput.ReadToEndAsync()
    if (-not $P.WaitForExit(30000)) { $P.Kill(); throw "$Line did not end" }
    [pscustomobject]@{ Code = $P.ExitCode; Text = ($text.Result + $said.Result).Trim() -replace "`r", '' }
}
function Finish($P, [int]$Code, [string]$Line) {
    $r = Complete $P $Line
    if ($r.Code -ne $Code) { throw "vein $Line ended with $($r.Code) instead of ${Code}: $($r.Text)" }
    $r.Text
}
function Vein([int]$Code, [string]$As, [string]$Line, [string]$Text = '') {
    $p = Begin $As $Line
    if ($Text) { $p.StandardInput.Write($Text) }
    $p.StandardInput.Close()
    Finish $p $Code $Line
}
function Git([string]$Dir, [string]$Line) {
    $r = Complete (Begin '' "-C `"$Dir`" $Line" 'git.exe') "git $Line"
    if ($r.Code -ne 0) { throw "git ${Line}: $($r.Text)" }
    $r.Text
}
function Check([bool]$Ok, [string]$What) { if (-not $Ok) { throw $What } }
# Starts a proposal as leader $As, which waits for the person.
function Propose([string]$As, [string]$Text, [string]$Line = 'team propose') {
    $p = Begin $As $Line
    $p.StandardInput.Write($Text)
    $p.StandardInput.Close()
    foreach ($i in 1..100) { if ((Vein 0 '' "team show $As") -match 'waits for the person') { return $p }; Start-Sleep -Milliseconds 50 }
    throw "the proposal of $As did not arrive"
}
# What the wait $P of thread $As was ended by, but for members that rest: these do nothing, so on a slow machine they do.
function News($P, [string]$As) {
    while ($true) {
        $seen = @((Finish $P 0 'team wait') -split "`n" | Where-Object { $_ -notmatch ' rests, but its task is not over' }) -join "`n"
        if ($seen) { return $seen }
        $P = Begin $As 'team wait'
    }
}
# Two waits of thread $As at once. The one that ends has to be told not to run again. Gives back the other.
function Get-Newer([string]$As) {
    $kept = Begin $As 'team wait'
    foreach ($i in 1..10) {
        $two = $kept, (Begin $As 'team wait')
        foreach ($j in 1..600) { if ($two[0].HasExited -or $two[1].HasExited) { break }; Start-Sleep -Milliseconds 50 }
        $old, $kept = if ($two[0].HasExited) { $two } else { $two[1], $two[0] }
        $r = Complete $old 'team wait'
        if ($r.Code -eq 1 -and $r.Text -match '^vein: a newer vein team wait of this agent .* do not run this one again$') { return $kept }
        # News of a member that rests can come in between.
        if ($r.Code -ne 0 -or $r.Text -notmatch ' rests, but its task is not over') { throw "a wait whose place was taken ended with $($r.Code): $($r.Text)" }
    }
    throw 'no wait took the place of another'
}
function Get-Thread([string]$Id) { (Vein 0 '' 'ls --json' | ConvertFrom-Json) | Where-Object { $_.id -eq $Id } }
# The arguments that thread $Id got, without quotes, once its program has written them.
function Get-Arguments([string]$Id) {
    $file = Join-Path $bin "args-$Id.txt"
    foreach ($i in 1..100) { if ((Test-Path $file) -and (Get-Item $file).Length -gt 0) { return (Get-Content $file -Raw).Trim() -replace '"', '' }; Start-Sleep -Milliseconds 50 }
    throw "$Id did not write its arguments"
}
# The programs that have the folder of this script on their command line, but for this one.
function Get-Left { @(Get-CimInstance Win32_Process | Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -like "*$(Split-Path $root -Leaf)*" }) }

$code = 1
try {
    New-Item -ItemType Directory $bin, $broken, $repo, $plain | Out-Null
    # Each says that it is there: a text waits for the first picture of an agent.
    foreach ($agent in 'claude', 'codex', 'agy') {
        Set-Content -Encoding ascii (Join-Path $bin "$agent.cmd") "@echo off`r`n>`"%~dp0args-%VEIN_THREAD%.txt`" echo %~n0 %*`r`necho ready`r`nset /p line=`r`nif not `"%line:~0,3%`"==`"ask`" exit 7`r`necho enter to confirm - esc to cancel`r`nset /p line=`r`nexit 7"
        $found = @(Get-Command $agent -All -CommandType Application)
        Check ($found.Count -eq 1 -and $found[0].Source -eq (Join-Path $bin "$agent.cmd")) "the script would find a real $agent"
    }
    # Found before the batch file, and cannot be started.
    Set-Content -Encoding ascii (Join-Path $broken 'claude.exe') 'no program'
    Git $repo 'init -q -b main' | Out-Null
    foreach ($c in 'user.name Test', 'user.email test@example.invalid', 'commit.gpgsign false') { Git $repo "config $c" | Out-Null }
    Set-Content -Encoding ascii (Join-Path $repo 'a.txt') 'one'
    Git $repo 'add -A' | Out-Null
    Git $repo 'commit -q -m first' | Out-Null
    Set-Content -Encoding ascii (Join-Path $repo 'b.txt') 'two'
    $trees = Join-Path $env:VEIN_HOME 'worktrees\shop'

    # The person starts a leader.
    Check ((Vein 0 '' 'team presets') -match '(?m)^Everyday +6 agents +2 levels') 'the presets are not right'
    Check ((Vein 3 't1' "team new --cwd `"$repo`"") -match 'only a person starts a team') 'an agent started a team'
    $said = Vein 0 '' "team new --cwd `"$repo`" --name `"dark mode`""
    Check ($said -match '^(t\d+)\nvein: 1 file with changes not committed') "new did not say what is left out: $said"
    $lead = $Matches[1]
    $t = Get-Thread $lead
    Check ($t.tree.branch -eq 'vein/dark-mode' -and $t.cwd -eq (Join-Path $trees 'dark-mode') -and $t.tree.into -eq 'main') "the leader is in $($t.cwd) on $($t.tree.branch)"
    Check ((Get-Arguments $lead) -match '^claude --settings .*--model opus --permission-mode acceptEdits Run this command in Bash and do what it says: \S+ team brief$') "the leader got: $(Get-Arguments $lead)"
    Check ((Vein 0 $lead 'team brief') -match '^You lead a team') 'the leader has no brief'

    # Its proposals.
    $text = "design [Design]: Look and colours`nicons under design [Small, fast tasks]: Redraw 12 icons`nbuild [Hard thinking]: Theme switch`nreview [Reviewing] reads: Reads both`nsuggest review claude sonnet: Two small changes`n"
    Check ((Vein 3 $lead 'team propose' "a [Nope]: x`n") -match 'line 1: there is no kind of work called Nope') 'a wrong proposal was not explained'
    $first = Propose $lead $text
    Check ((Vein 0 '' "team show $lead") -match '(?m)^Proposal 1 .*\n(.*\n)+review .*claude opus, the leader suggests sonnet \(reads\)  Reads both\n   Why sonnet: Two small changes$') 'the proposal is not shown'
    Check ((Vein 3 $lead "team decide $lead 1 yes") -match 'only a person agrees to a team') 'a leader agreed to its own team'
    Vein 0 '' "team decide $lead 1 no `"Too many`"" | Out-Null
    Check ((Finish $first 3 'team propose') -eq 'Too many') 'the leader did not get the reason'
    Check ((Vein 124 $lead 'team propose --timeout 1' $text) -match 'vein team wait tells') 'a proposal without an answer did not end'
    Vein 0 '' "team decide $lead 2 no" | Out-Null
    Check ((Vein 0 $lead 'team wait') -eq 'The person said not yet.') 'a late answer was lost'
    $last = Propose $lead $text
    Check ((Vein 1 '' "team decide $lead 2 yes") -match 'new proposal') 'an old proposal was agreed to'
    Vein 0 '' "team decide $lead 3 yes --model review=claude/sonnet" | Out-Null
    $seen = Finish $last 0 'team propose'
    Check ($seen -match '(?m)^  icons +- +not started +agy gemini-helium \(edits\)  Redraw 12 icons$' -and $seen -match '(?m)^review .* claude sonnet \(reads\)  Reads both') "the team that was agreed to is not right: $seen"

    # Members, each where it belongs and with its own arguments.
    Vein 0 $lead 'plan set' "design: Look`nbuild: Switch`nreview after design build: Read" | Out-Null
    Check ((Vein 3 $lead 'team start icons') -match 'design has not started yet') 'a helper started before its lead'
    Check ((Vein 3 $lead 'team start review') -match 'review waits for design, build') 'a member started before its task could begin'
    $design = Vein 0 $lead 'team start design "Mind the contrast"'
    $icons = Vein 0 $design 'team start icons'
    $t = Get-Thread $design
    Check ($t.tree.branch -eq 'vein/dark-mode-design' -and $t.cwd -eq (Join-Path $trees 'dark-mode-design') -and $t.tree.into -eq 'vein/dark-mode' -and $t.parent -eq $lead) "design is in $($t.cwd) on $($t.tree.branch)"
    $u = Get-Thread $icons
    Check ($u.tree.branch -eq $t.tree.branch -and $u.cwd -eq $t.cwd -and $u.parent -eq $design) "icons is in $($u.cwd) on $($u.tree.branch)"
    Check ((Get-Arguments $design) -match '^codex -m gpt-6\.3-astra --sandbox workspace-write Run this command .* team brief$') "design got: $(Get-Arguments $design)"
    Check ((Get-Arguments $icons) -match '^agy --model gemini-helium-medium --mode accept-edits --prompt-interactive Run this command .* team brief$') "icons got: $(Get-Arguments $icons)"
    $seen = Vein 0 $design 'team brief'
    Check ($seen -match '^You are design ' -and $seen -match 'Mind the contrast' -and $seen -match "plan done design `"result in a line`" --lead $lead") "the brief of design is not right: $seen"
    Check ((Vein 0 $icons 'team brief') -match "^You are icons .*You report to design \($design\)") 'the brief of icons is not right'

    # A program that does not start leaves no worktree behind, and gives its place back.
    $path = $env:PATH
    $env:PATH = "$broken;$path"
    Check ((Vein 1 $lead 'team start build') -match 'could not start') 'a broken program was started'
    $env:PATH = $path
    Check (-not (Test-Path (Join-Path $trees 'dark-mode-build')) -and -not (Git $repo 'branch --list vein/dark-mode-build')) 'its worktree is still there'
    $build = Vein 0 $lead 'team start build'
    Check ((Get-Thread $build).cwd -eq (Join-Path $trees 'dark-mode-build')) 'build is not in its worktree'

    # What an agent of a team may not do.
    $other = Vein 0 '' "run --name other --cwd `"$plain`" cmd.exe /d /q /k"
    Check ((Vein 3 $design 'run cmd.exe') -match 'vein team start NAME') 'a member ran a program'
    Check ((Vein 3 $design "run --cwd `"$repo`" --worktree mine cmd.exe") -match 'vein team start NAME') 'a member ran a program in a worktree'
    Check (-not (Test-Path (Join-Path $trees 'mine'))) 'the worktree of what was refused is still there'
    Check ((Vein 3 $lead "send $other hello") -match 'not in your team') 'a leader wrote to a thread outside of its team'
    Check ((Vein 3 $lead "ask $other hello --timeout 20") -match 'not in your team') 'a leader asked a thread outside of its team'
    Check ((Vein 3 $lead "commit $other -m x") -match "$other is not in your team") 'a leader committed for a thread outside of its team'
    Set-Content -Encoding ascii (Join-Path $t.cwd 'look.css') 'dark'
    Vein 0 $lead "commit $design -m Look" | Out-Null
    Check ((Git $repo 'log -1 --format=%s vein/dark-mode-design') -eq 'Look') 'the leader could not commit for a member'

    # Each piece of news ends one wait, and an agent has only one.
    $wait = Get-Newer $lead
    Vein 0 $build 'team report "Half of it works"' | Out-Null
    Check ((News $wait $lead) -eq "build ($build) says: Half of it works") 'the report did not end the wait'
    $wait = Begin $lead 'team wait'
    Vein 0 $design "plan done design `"All green`" --lead $lead" | Out-Null
    Check ((News $wait $lead) -eq 'design: done. All green') 'the end of a task did not end the wait'
    $wait = Begin $design 'team wait'
    Vein 0 $icons 'team report "8 of 12"' | Out-Null
    Check ((News $wait $design) -eq "icons ($icons) says: 8 of 12") 'the lead did not hear of its helper'
    Check ((Vein 3 $icons 'team wait') -match 'nobody is below icons') 'a helper waited for news'

    # Members end, by themselves or because of the leader.
    $wait = Begin $lead 'team wait'
    Check ((Vein 2 $other "send $build" 'bye') -match 'send needs a thread id and a text') 'an agent outside of a team sent what came on stdin'
    Check ((Vein 3 $design "send $other" 'bye') -match 'not in your team') 'a member sent what came on stdin outside of its team'
    Vein 0 $design "send $build" "bye`n" | Out-Null
    Check ((News $wait $lead) -eq "build ($build) has ended before its task was done, exit code 7") 'the leader did not hear of the end of a member'
    $again = Vein 0 $lead 'team start build'
    Check ($again -ne $build -and (Get-Thread $again).cwd -eq (Join-Path $trees 'dark-mode-build')) 'a member did not go on in its worktree'
    Vein 0 $again 'plan done build' | Out-Null
    $review = Vein 0 $lead 'team start review'
    Check ((Get-Thread $review).cwd -eq (Join-Path $trees 'dark-mode') -and (Get-Arguments $review) -match '--model sonnet --disallowedTools=Edit,Write,NotebookEdit Run') "review got: $(Get-Arguments $review)"
    Check ((Vein 3 $design 'team stop build') -match 'only the leader') 'a lead stopped one that is not below it'
    Vein 0 $lead 'team stop icons' | Out-Null
    $seen = Vein 0 $lead 'team show'
    Check ($seen -match "^$lead leads, 3 of 6 agents run, set up as Everyday" -and $seen -match "(?m)^  icons +$icons +exited" -and $seen -match '(?m)^build .*\(edits, vein/dark-mode-build\)  Theme switch$') "the team is not right: $seen"
    Check (((Vein 0 $lead 'team show --json') | ConvertFrom-Json).members.Count -eq 4) 'the JSON is not the team'

    # The person ends the whole team with one command.
    Check ((Vein 3 $lead "team end $lead") -match 'only a person ends a team') 'a leader ended its own team'
    Check ((Vein 2 '' 'team end') -match 'vein team end ID') 'end without an id'
    Check ((Vein 3 '' "team end $design") -match "vein team end $lead ends all of it") 'a member ended the team'
    Check ((Vein 1 '' 'team end t999') -eq (Vein 1 '' 'team show t999')) 'an unknown id'
    Check ((Vein 3 '' "team end $other") -eq (Vein 3 '' "team show $other")) 'a thread without a team'
    Check ((Get-Thread $design).status -ne 'exited') 'a refused end ended something'
    $seen = Vein 0 '' "team end $lead"
    Check ($seen -eq "ended $lead  leader`nended $design  design`nended $again  build`nended $review  review`nTheir threads and worktrees stay.`nBranch vein/dark-mode: the leader, where merged work is`nBranch vein/dark-mode-design: design, icons`nBranch vein/dark-mode-build: build") "the end says: $seen"
    foreach ($id in $lead, $design, $icons, $again, $review) { Check ((Get-Thread $id).status -eq 'exited') "$id runs or is gone" }
    Check ((Get-Thread $other).status -ne 'exited') 'the end of a team ended another thread'
    Check ((Vein 0 '' "team show $lead") -match ', over, ') 'the team is not over'
    Check ((Vein 0 '' "team end $lead") -match "^The team of $lead is over already\.") 'a second end'

    # Without git, and with one place left for two that start at the same moment.
    $said = Vein 0 '' "team new --preset quick-fix --cwd `"$plain`""
    Check ($said -match '^(t\d+)\nvein: .* is in no git repository, so all of the team work in the folder itself') "new did not say that there is no git: $said"
    $quick = $Matches[1]
    $ask = Propose $quick "a [Easier tasks]: One`nb [Easier tasks]: Two`nc [Easier tasks]: Three`nd [Easier tasks]: Four`n"
    Vein 0 '' "team decide $quick 1 yes" | Out-Null
    Finish $ask 0 'team propose' | Out-Null
    Check ((Get-Thread (Vein 0 $quick 'team start a')).cwd -eq $plain) 'a member without git is in another folder'
    $both = @((Begin $quick 'team start b'), (Begin $quick 'team start c')) | ForEach-Object { Complete $_ 'team start' }
    Check ((($both | ForEach-Object { $_.Code } | Sort-Object) -join ' ') -eq '0 3') "two started for one place: $($both | Out-String)"
    Check ((($both | Where-Object { $_.Code -eq 3 }).Text) -match '2 of 2 agents run') 'the reason is not right'
    Check ((Vein 0 $quick 'team show') -match ', 2 of 2 agents run') 'there are not two members'
    Git $plain 'init -q' | Out-Null
    Check ((Vein 0 '' "team new --cwd `"$plain`"") -match 'has no commit yet, so all of the team work in the folder itself') 'new did not say that there is no commit'

    # A thread goes, and its worktree only with the last one that has it.
    $lead = (Vein 0 '' "team new --cwd `"$repo`" --name parts") -split "`n" | Select-Object -First 1
    $ask = Propose $lead "look [Easier tasks]: Colours`nicons under look [Easier tasks]: Icons`nread [Reviewing] reads: Reads`n"
    Vein 0 '' "team decide $lead 1 yes" | Out-Null
    Finish $ask 0 'team propose' | Out-Null
    $look = Vein 0 $lead 'team start look'
    $icons = Vein 0 $look 'team start icons'
    $read = Vein 0 $lead 'team start read'
    $wait = Begin $lead 'team wait'
    Vein 0 '' "kill $read" | Out-Null
    Check ((News $wait $lead) -eq "read ($read) was stopped by the person before its task was done") 'the leader does not know who stopped a member'
    $of = @{ lead = (Join-Path $trees 'parts'); look = (Join-Path $trees 'parts-look') }
    Check ((Vein 0 '' "rm $read") -eq "the worktree $($of.lead) stays, because $lead has it too") 'a reader took the worktree of its leader along'
    Set-Content -Encoding ascii (Join-Path $of.look 'look.css') 'dark'
    Vein 0 $lead "commit $look -m Look" | Out-Null
    foreach ($name in 'icons', 'look') { Vein 0 $lead "team stop $name" | Out-Null }
    Check ((Vein 0 '' "rm $icons --force") -eq "the worktree $($of.look) stays, because $look has it too") 'a helper took the worktree of its lead along'
    $again = Vein 0 $lead 'team start look'
    Check ((Get-Thread $again).cwd -eq $of.look -and (Test-Path $of.lead)) 'look did not go on in its worktree'
    Vein 0 $lead 'team stop look' | Out-Null
    Vein 0 '' "rm $look" | Out-Null
    Check ((Vein 0 '' "rm $again") -eq '' -and -not (Test-Path $of.look)) 'the last thread left its worktree behind'
    $said = Vein 0 $lead 'team start look'
    Check ($said -match '^(t\d+)\nvein: branch vein/parts-look has commits ') "a start left commits behind without a word: $said"
    $look = $Matches[1]
    Check ((Get-Thread $look).tree.branch -eq 'vein/parts-look-2') 'look is not in a new worktree'

    # A question is for the person, and a member hears so.
    Vein 0 '' "send $lead ask" | Out-Null
    Check ((Vein 0 '' "wait $lead --for blocked --timeout 20") -eq 'blocked') 'the leader does not ask'
    $said = Vein 1 $look "send $lead hello"
    Check ($said -match 'that is for the person; send it again later$' -and $said -notmatch 'vein (keys|answer)') "a member was told to answer: $said"
    $said = Vein 4 $look "ask $lead hello --timeout 20"
    Check ($said -match 'is for the person' -and $said -notmatch 'nswer with') "a member that asks was told to answer: $said"
    Check ((Vein 1 '' "send $lead hello") -match 'then answer with vein keys$') 'the person was not told how to answer'

    # A send without a text gives up when nobody writes to its stdin.
    $from = [Diagnostics.Stopwatch]::StartNew()
    Check ((Finish (Begin $look "send $lead") 2 'send') -match 'no text .* on stdin' -and $from.Elapsed.TotalSeconds -lt 20) 'a send without a text did not give up'

    # Plans of another team are not for its agents, but the person and those outside of teams change them as before.
    Vein 0 $lead 'plan set' "look: Colours`n" | Out-Null
    foreach ($line in "plan done look --lead $lead", "plan start look --lead $lead", "plan drop --lead $lead") { Check ((Vein 3 $quick $line) -match "$lead is not in your team") "a leader ran in another team: $line" }
    Check ((Vein 3 $quick "plan set --lead $lead" "x: Y`n") -match "$lead is not in your team") 'a leader replaced the plan of another team'
    Vein 0 $other "plan done look --lead $lead" | Out-Null
    Vein 0 '' "plan start look --lead $lead" | Out-Null
    Vein 0 $look 'plan done look' | Out-Null

    # While members run, their leader's thread stays, because the limits go with it.
    Vein 0 '' "keys $lead enter" | Out-Null
    Vein 0 '' "wait $lead --for exited --timeout 20" | Out-Null
    foreach ($how in '', ' --force', ' --keep') { Check ((Vein 3 '' "rm $lead$how") -eq "vein: members of its team still run; vein team end $lead ends them") "rm$how of a leader" }
    Check ((Test-Path $of.lead) -and (Vein 3 $look "send $other hello") -match 'not in your team') 'the limits of a team are gone'
    Vein 0 '' "team end $lead" | Out-Null
    Vein 0 '' "rm $lead" | Out-Null
    Check (-not (Test-Path $of.lead)) 'the worktree of the leader is still there'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
} finally {
    $ErrorActionPreference = 'Continue'
    if (Test-Path (Join-Path $env:VEIN_HOME 'server.json')) { try { Vein 0 '' 'server stop --force' | Out-Null } catch { Write-Output "$_"; $code = 1 } }
    foreach ($i in 1..50) { $left = Get-Left; if (-not $left) { break }; Start-Sleep -Milliseconds 100 }
    if ($left) { Write-Output "FAILED: still running: $(($left | ForEach-Object { "$($_.ProcessId) $($_.CommandLine)" }) -join '; ')"; $code = 1 }
    $env:VEIN_HOME, $env:VEIN_THREAD, $env:PATH = $before
    foreach ($i in 1..20) { Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue; if (-not (Test-Path $root)) { break }; Start-Sleep -Milliseconds 100 }
    if (Test-Path $root) { Write-Output "FAILED: $root is still there"; $code = 1 }
}
if ($code -eq 0) { Write-Output 'ok: team new, propose, decide, start, wait, report, stop, show, end, rm and plan' }
exit $code
