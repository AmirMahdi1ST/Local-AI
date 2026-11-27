@echo off
chcp 65001 >nul
title Local AI Hub - Browser Coding Agent Mode (Port 8090)

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"

echo ==============================================================
echo   Local Offline AI Hub - Browser Agent Mode (File Read/Write)
echo   Web Agent URL: http://127.0.0.1:8090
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
echo [INFO] All Browser Agent tools enabled (list folders, search, read/write/edit files, shell)
echo [NOTE] First message in a new chat takes ~35-50s on CPU to cache agent tools.
echo        Keep this window open!
echo.

start "" cmd /c "timeout /t 2 >nul & start http://127.0.0.1:8090"

if exist "%ROOT%\templates\presets.ini" (
    "%ROOT%\bin\llama-server.exe" --models-dir "%ROOT%\models" --models-preset "%ROOT%\templates\presets.ini" --models-max 1 -t 4 -np 1 -c 32768 -ctk q8_0 -ctv q8_0 --context-shift --jinja --tools file_glob_search,read_file,write_file,edit_file --host 127.0.0.1 --port 8090
) else (
    "%ROOT%\bin\llama-server.exe" --models-dir "%ROOT%\models" --models-max 1 -t 4 -np 1 -c 32768 -ctk q8_0 -ctv q8_0 --context-shift --jinja --tools file_glob_search,read_file,write_file,edit_file --host 127.0.0.1 --port 8090
)

pause
