@echo off
if not exist "%~dp0lag-check.ps1" (
    echo Unzip the download first: right-click the ZIP file, choose Extract All, then run this again.
    pause
    exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0lag-check.ps1"
pause
