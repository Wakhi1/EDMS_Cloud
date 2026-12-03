@echo off
rem Starts the EDMS local tools (watched-folder agent and/or scan bridge).
rem Which ones run is set in .env: RUN_AGENT / RUN_SCAN_BRIDGE.
rem Close this window or press Ctrl+C to stop.
title EDMS local tools
cd /d "%~dp0"
where node >NUL 2>NUL || (echo Node.js 18 or later is required: https://nodejs.org & pause & exit /b 1)
node start.js %*
pause
