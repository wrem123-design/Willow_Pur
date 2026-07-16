@echo off
setlocal
title Willow Free Installer
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-free.ps1"
set "EXIT_CODE=%ERRORLEVEL%"
echo.
if not "%EXIT_CODE%"=="0" echo Installation failed with exit code %EXIT_CODE%.
pause
exit /b %EXIT_CODE%
