@echo off
chcp 65001 >nul
title Sync Models with VS Code Continue
set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"

powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\bin\auto_setup.ps1"
echo.
echo Done! Restart or reload VS Code to see newly added models in Continue.
pause
