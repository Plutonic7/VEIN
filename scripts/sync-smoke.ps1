# Checks vein sync from the outside: it only shows when told to, passes on a change, takes it back, and
# never prints the value of a variable.
#
# All home folders are made up. The stand-in for Claude Code only writes down that it was called.
param([string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'))
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-sync-" + [Guid]::NewGuid().ToString('N'))
$user = Join-Path $root 'user'
$key = 'planted-' + [Guid]::NewGuid().ToString('N')
$said = New-Object Text.StringBuilder

# Runs vein with the made-up homes, inside what looks like a session of Claude Code, and checks its exit code.
function Vein([int]$Code, [string]$Line, [string]$Typed = "", [switch]$Leave) {
    $start = New-Object Diagnostics.ProcessStartInfo $Vein, $Line
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $set = @{
        USERPROFILE = $user; VEIN_HOME = "$root\vein"; CODEX_HOME = "$user\.codex"; CLAUDE_CONFIG_DIR = "$user\.claude"
        CLAUDECODE = '1'; PATH = "$root\bin;$env:PATH"
    }
    foreach ($name in $set.Keys) { $start.EnvironmentVariables[$name] = $set[$name] }
    $p = [Diagnostics.Process]::Start($start)
    if ($Typed) { $p.StandardInput.Write($Typed) }
    $p.StandardInput.Close()
    $problems = $p.StandardError.ReadToEndAsync()
    $out = if ($Leave) { $p.StandardOutput.ReadLine(); $p.StandardOutput.Close() } else { $p.StandardOutput.ReadToEnd() }
    if (-not $p.WaitForExit(20000)) { $p.Kill(); throw "vein $Line does not end" }
    $text = ($out + $problems.Result).Trim()
    [void]$said.AppendLine($text)
    if ($p.ExitCode -ne $Code) { throw "vein $Line ended with $($p.ExitCode) instead of ${Code}: $text" }
    $text
}
function Check([bool]$Ok, [string]$What) { if (-not $Ok) { throw $What } }
function Put([string]$Path, [string]$Text) {
    New-Item -ItemType Directory -Force (Split-Path $Path) | Out-Null
    [IO.File]::WriteAllText($Path, $Text)
}
# Every file that the agents have, with a checksum.
function Get-State { (Get-ChildItem $user -Recurse -File -Force | Get-FileHash | Sort-Object Path | ForEach-Object { "$($_.Path) $($_.Hash)" }) -join "`n" }

$code = 1
try {
    Put "$root\bin\claude.cmd" "@echo called>>`"%~dp0called.txt`"`r`n@exit /b 1`r`n"
    foreach ($dir in "$user\.claude\skills\tidy", "$user\.agents\skills\tidy") { Put "$dir\SKILL.md" 'first' }
    Put "$user\.claude\skills\fresh\SKILL.md" 'new'
    Put "$user\.codex\config.toml" "# mine`r`n[mcp_servers.box]`r`ncommand = `"box`"`r`nenv = { BOX_KEY = `"$key`" }`r`n"
    Put "$user\.gemini\config\mcp_config.json" "{`"mcpServers`": {`"box`": {`"command`": `"box`", `"env`": {`"BOX_KEY`": `"$key`"}}}}"
    Put "$user\.claude\.claude.json" '{"mcpServers": {}}'
    # A plugin that only Claude Code has, with stand-ins for the other two.
    Put "$root\bin\codex.cmd" "@echo called>>`"%~dp0called.txt`"`r`n@exit /b 1`r`n"
    Put "$root\bin\agy.cmd" "@echo called>>`"%~dp0called.txt`"`r`n@exit /b 1`r`n"
    Put "$root\plugin\hooks\hooks.json" '{}'
    Put "$user\.claude\plugins\known_marketplaces.json" '{"shop": {"source": {"source": "github", "repo": "a/shop"}}}'
    Put "$user\.claude\plugins\installed_plugins.json" (@{ version = 2; plugins = @{ 'plug@shop' = @(@{ scope = 'user'; version = '1.0.0'; installPath = "$root\plugin" }) } } | ConvertTo-Json -Depth 5)

    $before = Get-State
    $shown = Vein 0 'sync --show'
    Check ($shown -match 'new\s+fresh \(skill\)' -and $shown -match 'BOX_KEY' -and $shown -match '1 more are the same') "sync --show does not say what differs: $shown"
    Check ($shown -match 'skills\.json') "sync --show does not say that Antigravity has to hear of the shared folder: $shown"
    Check ($shown -match 'new\s+plug \(plugin\)\s+Claude Code -> Codex, Antigravity' -and $shown -match 'hooks that run by themselves') "sync --show does not say what the plugin is: $shown"
    $json = (Vein 0 'sync --show --json') | ConvertFrom-Json
    Check ($json.folder -eq $true) 'sync --show --json does not say that Antigravity has to hear of the shared folder'
    Check (@($json.steps | Where-Object { $_.name -eq 'box' }).Count -eq 1) 'sync --show --json does not have the server'
    # Without a person there is nobody to ask.
    Vein 0 'sync' | Out-Null
    Check ((Get-State) -eq $before) 'showing changed something'

    # Remembers the skill that is the same everywhere. What needs an answer is left.
    $left = Vein 0 'sync --yes'
    Check ($left -match 'Left for later:.*fresh.*plug') "sync --yes does not say what it left: $left"
    Check ((Get-State) -eq $before) 'sync --yes wrote something that needs an answer'
    Put "$user\.agents\skills\tidy\SKILL.md" 'second'
    $before = Get-State
    Check ((Vein 0 'sync --yes') -match 'Wrote 1 change\.') 'sync --yes did not pass on the change'
    Check ([IO.File]::ReadAllText("$user\.claude\skills\tidy\SKILL.md") -eq 'second') 'the change did not arrive'
    Check ((Vein 0 'sync --undo') -match 'Took back 1 change\.') 'sync --undo did not say what it did'
    Check ((Get-State) -eq $before) 'undo did not bring back what was there'
    Check ((Vein 1 'sync --undo') -match 'no sync to undo') 'a second undo found something'

    # The way of the window: what a person answered to what was shown, and only while that is still so.
    $now = (Vein 0 'sync --show --json') | ConvertFrom-Json
    $at = [array]::IndexOf(@($now.steps | ForEach-Object { $_.name }), 'fresh')
    $yes = @{ act = 'Write'; answers = @(@{ step = $now.steps[$at]; stamp = $now.facts[$at].stamp; choice = 'Share' }) } | ConvertTo-Json -Depth 9 -Compress
    Put "$user\.claude\skills\fresh\SKILL.md" 'newer'
    Check ((Vein 1 'sync --answers' $yes) -match 'fresh has changed since it was shown') 'an answer to something else was taken'
    Check (-not (Test-Path "$user\.agents\skills\fresh")) 'an old answer wrote something'
    Put "$user\.claude\skills\fresh\SKILL.md" 'new'
    $lines = @((Vein 0 'sync --answers' $yes) -split "`n" | ForEach-Object { $_ | ConvertFrom-Json })
    Check ($lines.Count -eq 2 -and -not $lines[0].done -and $lines[1].done -and -not $lines[1].problem) 'sync --answers does not tell what it does'
    Check ([IO.File]::ReadAllText("$user\.agents\skills\fresh\SKILL.md") -eq 'new') 'sync --answers did not write'
    $run = ((Vein 0 'sync --show --json') | ConvertFrom-Json).last.id
    Vein 0 'sync --answers' (@{ act = 'Undo'; run = $run } | ConvertTo-Json -Compress) | Out-Null
    Check (-not (Test-Path "$user\.agents\skills\fresh")) 'sync --answers did not take it back'
    Check ((Vein 1 'sync --answers' 'x') -match 'cannot be read') 'answers that make no sense were taken'
    # When the window closes, nobody reads what it says any more. It goes on all the same.
    1..12 | ForEach-Object { Put "$user\.claude\skills\many$_\SKILL.md" 'one of many' }
    $now = (Vein 0 'sync --show --json') | ConvertFrom-Json
    $many = @(0..($now.steps.Count - 1) | Where-Object { $now.steps[$_].name -like 'many*' } | ForEach-Object { @{ step = $now.steps[$_]; stamp = $now.facts[$_].stamp; choice = 'Share' } })
    Vein 0 'sync --answers' (@{ act = 'Write'; answers = $many } | ConvertTo-Json -Depth 9 -Compress) -Leave | Out-Null
    Check (@(Get-ChildItem "$user\.agents\skills" -Filter 'many*').Count -eq 12) 'a sync that nobody listens to any more did not finish'
    $run = ((Vein 0 'sync --show --json') | ConvertFrom-Json).last.id
    Vein 0 'sync --answers' (@{ act = 'Undo'; run = $run } | ConvertTo-Json -Compress) | Out-Null
    1..12 | ForEach-Object { Remove-Item -Recurse "$user\.claude\skills\many$_" }

    # A file that is not valid stays, and is named.
    Put "$user\.codex\config.toml" "[mcp_servers.box`r`nenv = `"$key`""
    $before = Get-State
    Check ((Vein 1 'sync --yes') -match 'config\.toml: it is not valid TOML') 'a broken file was not named'
    Check ([IO.File]::ReadAllText("$user\.codex\config.toml") -match '^\[mcp_servers\.box\r\n') 'a broken file was changed'

    Check (-not (Test-Path "$root\bin\called.txt")) 'an agent was called without a yes'
    Check (-not $said.ToString().Contains($key)) 'the value of a variable was printed'
    Write-Output 'sync: ok'
    $code = 0
} catch {
    Write-Output "sync: FAILED: $_"
} finally {
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
