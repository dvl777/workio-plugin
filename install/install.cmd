@echo off
rem Installs the Workio plugin for the AI clients found on this computer:
rem runs install.ps1 next to this file. Double-click it: Windows opens .ps1
rem files in Notepad instead of running them.

setlocal
call :detect_double_click
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
set "RC=%ERRORLEVEL%"
if defined WORKIO_PAUSE (
    echo.
    pause
)
exit /b %RC%

rem Started from Explorer, cmd runs as "cmd.exe /c ..." and closes the window
rem as soon as the script ends: keep it open so the result can be read.
:detect_double_click
set "WORKIO_PAUSE="
setlocal EnableDelayedExpansion
set "P="
rem Quotes are stripped first and the substitution stays out of "if":
rem either one breaks the comparison.
set "CL=!cmdcmdline:"=!"
set "X=!CL: /c =!"
if not "!X!"=="!CL!" set "P=1"
endlocal & set "WORKIO_PAUSE=%P%"
exit /b 0
