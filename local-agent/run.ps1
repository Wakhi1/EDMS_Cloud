# local-agent/run.ps1
# Runs ONE scan-and-upload pass of agent.js and exits — for Windows Task
# Scheduler on a repeating trigger, if you prefer that to leaving start.bat
# running. (Action: "Start a program", Program: powershell.exe, Arguments:
# -NoProfile -ExecutionPolicy Bypass -File "C:\path\to\local-agent\run.ps1")
# See README.md. Don't use both this and start.bat's agent at once.
$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot
node agent.js --once
