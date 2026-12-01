
@echo off
title Sparxer Installer
setlocal

echo.
echo ============================
echo      SPARXER INSTALLER
echo ============================
echo.

set "SPX_DIR=%LOCALAPPDATA%\Sparxer"

if not exist "%SPX_DIR%" mkdir "%SPX_DIR%"

echo [1/6] Installing Python...

where py >nul 2>&1
if errorlevel 1 (
    winget install --id Python.Python.3.13 -e --silent --accept-package-agreements --accept-source-agreements
)

set "PYTHON_EXE=%LOCALAPPDATA%\Programs\Python\Python313\python.exe"

if not exist "%PYTHON_EXE%" (
    where python >nul 2>&1
    if errorlevel 1 (
        echo Python installation failed.
        pause
        exit /b 1
    )
    set "PYTHON_EXE=python"
)

echo.
echo [2/6] Installing Ollama...

powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://ollama.com/install.ps1 | iex"

echo.
echo [3/6] Downloading Sparxer...

curl -fL "https://pkg.rennivik.xyz/sparxer.py" -o "%SPX_DIR%\sparxer.py"

if errorlevel 1 (
    echo Failed to download sparxer.py
    pause
    exit /b 1
)

echo.
echo [4/6] Installing Python dependencies...

"%PYTHON_EXE%" -m pip install --upgrade pip
"%PYTHON_EXE%" -m pip install ollama mss pillow keyboard customtkinter

if errorlevel 1 (
    echo Dependency installation failed.
    pause
    exit /b 1
)

echo.
echo [5/6] Downloading Qwen vision model...

echo Starting Ollama...
start "" ollama
timeout /t 5 /nobreak >nul

ollama pull qwen3-vl:4b

if errorlevel 1 (
    echo Model download failed.
    pause
    exit /b 1
)

echo.
echo [6/6] Creating SPX command...

(
    echo @echo off
    echo py -3 "%%~dp0sparxer.py" %%*
) > "%SPX_DIR%\spx.cmd"

powershell -NoProfile -Command ^
 "$p = [Environment]::GetEnvironmentVariable('Path','User'); $d = '%SPX_DIR%'; if (($p -split ';') -notcontains $d) { [Environment]::SetEnvironmentVariable('Path', (($p.TrimEnd(';') + ';' + $d).Trim(';')), 'User') }"

if errorlevel 1 (
    echo Failed to update PATH.
    pause
    exit /b 1
)

set "PATH=%SPX_DIR%;%PATH%"

echo.
echo ============================
echo    SPARXER INSTALLED
echo ============================
echo.
echo Open a NEW terminal and type:
echo.
echo     spx
echo.
echo To launch directly:
echo     spx
echo.
pause
