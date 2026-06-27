@echo off
chcp 65001 >nul
setlocal
set "SCRIPT=%~dp0tools\aquacloud-codex-safe-setup.ps1"

if not exist "%SCRIPT%" (
  echo 未找到 AquaCloud 设置脚本。
  echo.
  echo 预期文件：
  echo %SCRIPT%
  echo.
  echo 请先完整解压 ZIP 压缩包，然后运行：
  echo AquaCloud-Codex-Setup.cmd
  echo.
  echo 不要直接在 ZIP 压缩包预览窗口里运行这个文件。
  pause
  exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%"
if errorlevel 1 (
  echo.
  echo AquaCloud 设置工具无法启动。请检查 Windows PowerShell 是否可用。
  pause
)

endlocal
