@echo off
setlocal EnableExtensions
chcp 65001 >nul

set "SCRIPT=%~dp0src\powershell\NetBoost_Command_Center.ps1"
if not exist "%SCRIPT%" (
    echo [ERROR] Khong tim thay file PowerShell:
    echo "%SCRIPT%"
    if "%~1"=="" pause
    exit /b 2
)

set "PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS_EXE%" set "PS_EXE=powershell.exe"

if not "%~1"=="" goto :Run

net session >nul 2>&1
if %errorLevel% == 0 goto :Run

echo [INFO] Dang yeu cau quyen Administrator...
set "NETBOOST_ELEVATE_BAT=%~f0"
"%PS_EXE%" -NoProfile -Command "try { $p = Start-Process -FilePath $env:NETBOOST_ELEVATE_BAT -Verb RunAs -PassThru -Wait -ErrorAction Stop; exit $p.ExitCode } catch { $e = $_.Exception; while ($e) { if ($e -is [System.ComponentModel.Win32Exception] -and $e.NativeErrorCode -eq 1223) { exit 1223 }; $e = $e.InnerException }; Write-Host $PSItem.Exception.Message -ForegroundColor Red; exit 1 }"
exit /b %errorlevel%

:Run
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
exit /b %errorlevel%
