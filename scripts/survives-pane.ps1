# Checks that a server outlives the terminal pane it was first started from.
#
# A first server runs a pane, and the command in that pane starts a second server. Killing the
# pane must leave the second server and its thread running. Uses temporary folders only.
param([string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'))
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-survives-" + [Guid]::NewGuid().ToString('N'))
$outer = Join-Path $root 'outer'
$inner = Join-Path $root 'inner'
$before = $env:VEIN_HOME

function Invoke-Vein([string]$HomeDir) {
    $env:VEIN_HOME = $HomeDir
    & $Vein @args
}

# Calls $Check until it answers with something, for at most 15 seconds.
function Wait-Until([scriptblock]$Check, [string]$What) {
    $until = (Get-Date).AddSeconds(15)
    while ((Get-Date) -lt $until) {
        $got = & $Check
        if ($got) { return $got }
        Start-Sleep -Milliseconds 100
    }
    throw "gave up waiting for $What"
}

$code = 1
try {
    New-Item -ItemType Directory $outer, $inner | Out-Null
    $script = Join-Path $root 'start-inner.cmd'
    Set-Content -Encoding ascii $script "@set VEIN_HOME=$inner`r`n@`"$Vein`" run cmd.exe`r`n@pause >nul"
    $pane = Invoke-Vein $outer run $script
    if ($LASTEXITCODE -ne 0) { throw 'the first server did not start' }

    Wait-Until { Test-Path (Join-Path $inner 'server.json') } 'the second server' | Out-Null
    Wait-Until { (Invoke-Vein $inner ls) -match 'cmd' } 'its thread' | Out-Null

    Invoke-Vein $outer kill $pane
    if ((Invoke-Vein $outer wait $pane --for exited --timeout 10) -ne 'exited') { throw 'the pane did not close' }
    Start-Sleep -Seconds 1

    $left = Invoke-Vein $inner ls --json | ConvertFrom-Json
    if (@($left).Count -eq 1 -and @($left)[0].status -ne 'Exited') {
        Write-Output "ok: thread $(@($left)[0].id) outlived the pane its server was started from"
        $code = 0
    } else {
        Write-Output "FAILED: the second server's thread is gone or has exited"
    }
} catch {
    Write-Output "FAILED: $_"
} finally {
    $ErrorActionPreference = 'Continue'
    foreach ($h in $inner, $outer) {
        if (Test-Path (Join-Path $h 'server.json')) { Invoke-Vein $h server stop --force }
    }
    $env:VEIN_HOME = $before
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
