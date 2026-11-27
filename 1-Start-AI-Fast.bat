@echo off
chcp 65001 >nul
title Local AI Hub - Fast Chat + VS Code Agent (Port 8090)

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"

echo ==============================================================
echo   Local Offline AI Hub (Multi-Model Router + VS Code Agent)
echo   Web Chat URL: http://127.0.0.1:8090
echo ==============================================================

:: Download engine automatically on first run if missing (for fresh GitHub clones)
if not exist "%ROOT%\bin\llama-server.exe" (
    echo [INFO] llama-server.exe not found in .\bin. Running first-time engine setup...
    powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\bin\install_engine.ps1"
)

:: Close any old server instance to free RAM
taskkill /F /IM llama-server.exe >nul 2>&1

:: Auto-discover all .gguf models in .\models and sync with VS Code Continue (100% offline PowerShell)
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\bin\auto_setup.ps1"

echo.
echo [INFO] Opening http://127.0.0.1:8090 in your browser...
echo [NOTE] First message after choosing a model takes ~15-25s to load from disk into RAM.
echo        All next messages take ~1-3 seconds! Keep this window open.
echo.

start "" cmd /c "timeout /t 2 >nul & start http://127.0.0.1:8090"

if exist "%ROOT%\templates\presets.ini" (
    "%ROOT%\bin\llama-server.exe" --models-dir "%ROOT%\models" --models-preset "%ROOT%\templates\presets.ini" --models-max 1 -t 4 -np 1 -c 32768 -n -1 --reasoning-budget -1 -ctk q8_0 -ctv q8_0 --context-shift --jinja --cors-origins "*" --host 127.0.0.1 --port 8090
) else (
    "%ROOT%\bin\llama-server.exe" --models-dir "%ROOT%\models" --models-max 1 -t 4 -np 1 -c 32768 -n -1 --reasoning-budget -1 -ctk q8_0 -ctv q8_0 --context-shift --jinja --cors-origins "*" --host 127.0.0.1 --port 8090
)

pause
