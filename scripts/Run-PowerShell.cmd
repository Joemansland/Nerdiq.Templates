@echo off
setlocal

rem Verify that PowerShell 7 is available.
where pwsh.exe >nul 2>&1

if errorlevel 1 (
    echo PowerShell 7.4 or later is required.
    echo Install it using:
    echo winget install --id Microsoft.PowerShell --source winget --exact
    exit /b 1
)

rem Execute the PowerShell script and forward arguments.
pwsh.exe -NoProfile -File %*

exit /b %errorlevel%
