# local-agent/run-scan-bridge.ps1
# Starts the NAPS2 scan bridge (scan-bridge.js) and keeps it running. Register
# this in Windows Task Scheduler with an "At log on" trigger (Action: "Start a
# program", Program: powershell.exe, Arguments: -NoProfile -WindowStyle Hidden
# -ExecutionPolicy Bypass -File "C:\path\to\local-agent\run-scan-bridge.ps1")
# and "Run only when user is logged on" — scanner drivers need the signed-in
# user's desktop session. See README.md.
$ErrorActionPreference = 'Continue'
Set-Location -Path $PSScriptRoot
while ($true) {
    node scan-bridge.js
    # Exit code 1 right away usually means the port is taken (already running).
    Start-Sleep -Seconds 10
}
