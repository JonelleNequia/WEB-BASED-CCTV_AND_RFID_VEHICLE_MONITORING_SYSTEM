@echo off
setlocal DisableDelayedExpansion
title PHILCST Windows Setup
echo Opening PHILCST guided setup. Windows will ask for administrator permission.
set "VMS_PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "VMS_PS=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
"%VMS_PS%" -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0setup.ps1"
if errorlevel 1 (
  echo Setup did not finish. Keep the error above for your administrator.
  echo If school policy blocks scripts, ask school IT. Do not change machine policy.
  pause
  exit /b 1
)
endlocal
