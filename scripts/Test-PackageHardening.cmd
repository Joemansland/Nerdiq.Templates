@echo off
setlocal

rem Execute the corresponding PowerShell script using the shared launcher.
call "%~dp0Run-PowerShell.cmd" "%~dpn0.ps1" %*

exit /b %errorlevel%
