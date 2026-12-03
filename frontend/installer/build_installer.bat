@echo off
rem Builds the Windows release against the live server, then the EDMS installer.
rem Usage: installer\build_installer.bat [api-base-url]
setlocal
cd /d "%~dp0.."

set "API_BASE_URL=%~1"
if "%API_BASE_URL%"=="" set "API_BASE_URL=https://edms.docsecuresd.com"

echo Building release for %API_BASE_URL% ...
call flutter build windows --release --dart-define=API_BASE_URL=%API_BASE_URL%
if errorlevel 1 exit /b 1

set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if not exist "%ISCC%" set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"
"%ISCC%" installer\edms.iss
if errorlevel 1 exit /b 1

echo.
echo Installer written to %CD%\Outputs
