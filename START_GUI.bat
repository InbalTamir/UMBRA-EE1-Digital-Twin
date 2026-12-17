@echo off
setlocal
cd /d "%~dp0"
where py >nul 2>nul
if %errorlevel% equ 0 (
    py -3 python\gui\app.py
) else (
    where python >nul 2>nul
    if errorlevel 1 (
        echo Python 3.10 or newer is required. Install from https://www.python.org/downloads/
        pause
        exit /b 1
    )
    python python\gui\app.py
)
if errorlevel 1 (
    echo Dashboard could not start. Check Python installation or whether port 8050 is in use.
    pause
)
endlocal
