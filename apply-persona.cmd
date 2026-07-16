@echo off
setlocal EnableExtensions
REM Windows launcher for apply-persona.win.sh (Git Bash / WSL bash)
REM Usage:
REM   apply-persona.cmd
REM   apply-persona.cmd my-game
REM   apply-persona.cmd my-game -t main -m hey
REM   apply-persona.cmd my-game -i

set "SCRIPT_DIR=%~dp0"
set "BASH_SCRIPT=%SCRIPT_DIR%apply-persona.bash"

if not exist "%BASH_SCRIPT%" (
  echo error: missing "%BASH_SCRIPT%"
  exit /b 1
)

REM Prefer Git Bash, then WSL bash
set "BASH_EXE="
if exist "%ProgramFiles%\Git\bin\bash.exe" set "BASH_EXE=%ProgramFiles%\Git\bin\bash.exe"
if not defined BASH_EXE if exist "%ProgramFiles(x86)%\Git\bin\bash.exe" set "BASH_EXE=%ProgramFiles(x86)%\Git\bin\bash.exe"
if not defined BASH_EXE if exist "%LocalAppData%\Programs\Git\bin\bash.exe" set "BASH_EXE=%LocalAppData%\Programs\Git\bin\bash.exe"

if defined BASH_EXE (
  "%BASH_EXE%" "%BASH_SCRIPT%" %*
  exit /b %ERRORLEVEL%
)

where bash >nul 2>&1
if %ERRORLEVEL%==0 (
  bash "%BASH_SCRIPT%" %*
  exit /b %ERRORLEVEL%
)

where wsl >nul 2>&1
if %ERRORLEVEL%==0 (
  REM Convert Windows path to WSL path and run
  wsl bash -lc "bash \"$(wslpath -a '%BASH_SCRIPT%')\" %*"
  exit /b %ERRORLEVEL%
)

echo error: no bash found.
echo Install one of:
echo   - Git for Windows  https://git-scm.com/download/win
echo   - WSL              wsl --install
exit /b 1
