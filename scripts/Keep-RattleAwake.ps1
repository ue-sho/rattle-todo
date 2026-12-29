param([string]$Distro = "Ubuntu", [string]$Session = "rattle-bootstrap")
$ErrorActionPreference = "Stop"
if ($Session -notmatch '^[a-zA-Z0-9_-]+$') { throw "Invalid tmux session" }
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class RattlePower {
    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern uint SetThreadExecutionState(uint flags);
}
'@
$log = Join-Path $PSScriptRoot "rattle-awake.log"
function Write-RattleEvent([string]$message) {
    Add-Content -LiteralPath $log -Value ("{0:o} {1} {2}" -f (Get-Date), $Session, $message)
}
try {
    if ([RattlePower]::SetThreadExecutionState(2147483649) -eq 0) { throw "Sleep request failed" }
    Write-RattleEvent "awake pid=$PID"
    # Keep a foreground WSL client for the lifetime of this particular tmux session.
    wsl.exe -d $Distro --cd '~' --exec /bin/bash -lc "while tmux has-session -t '=$Session' 2>/dev/null; do sleep 30; done"
    if ($LASTEXITCODE -ne 0) { throw "WSL client failed ($LASTEXITCODE)" }
} finally {
    [void][RattlePower]::SetThreadExecutionState(2147483648)
    Write-RattleEvent "released"
}
