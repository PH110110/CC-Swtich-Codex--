@echo off
setlocal
set "SCRIPT=%~dp0tools\aquacloud-codex-safe-setup.ps1"

if not exist "%SCRIPT%" (
  echo AquaCloud setup script was not found.
  echo.
  echo Expected file:
  echo %SCRIPT%
  echo.
  echo Please extract the full ZIP package first, then run:
  echo AquaCloud-Codex-Setup.cmd
  echo.
  echo Do not run this file directly from inside the ZIP preview window.
  pause
  exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%"
if errorlevel 1 (
  echo.
  echo AquaCloud setup could not start. Please check whether Windows PowerShell is available.
  pause
)

endlocal
