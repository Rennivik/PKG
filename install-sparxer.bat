@echo off
setlocal EnableExtensions
title Sparxer Installer

echo.
echo ============================
echo      SPARXER INSTALLER
echo ============================
echo.

set "SPX_DIR=%LOCALAPPDATA%\Sparxer"
set "VENV_DIR=%SPX_DIR%\venv"
set "SPX_URL=https://pkg.rennivik.xyz/sparxer.py"

if not exist "%SPX_DIR%" mkdir "%SPX_DIR%"

rem ------------------------------------------------------------
echo [1/5] Checking Python...
call :find_python
if defined PYTHON_EXE goto :python_ok

echo Python not found. Installing Python 3.13 with winget...
where winget >nul 2>&1
if errorlevel 1 (
    echo winget is not available. Install Python 3.13 from python.org, then run this again.
    goto :fail
)
winget install --id Python.Python.3.13 -e --silent --accept-package-agreements --accept-source-agreements
call :find_python
if not defined PYTHON_EXE (
    echo Python was installed but could not be located. Close this window and run the installer again.
    goto :fail
)

:python_ok
echo Using Python: %PYTHON_EXE%

rem ------------------------------------------------------------
echo.
echo [2/5] Setting up Python environment...
if not exist "%VENV_DIR%\Scripts\python.exe" (
    "%PYTHON_EXE%" -m venv "%VENV_DIR%"
    if errorlevel 1 (
        echo Failed to create the virtual environment.
        goto :fail
    )
)
"%VENV_DIR%\Scripts\python.exe" -m pip install --upgrade pip --quiet
"%VENV_DIR%\Scripts\python.exe" -m pip install --upgrade ollama mss pillow keyboard customtkinter
if errorlevel 1 (
    echo Dependency installation failed.
    goto :fail
)

rem ------------------------------------------------------------
echo.
echo [3/5] Checking Ollama...
call :find_ollama
if defined OLLAMA_EXE goto :ollama_ok

echo Installing Ollama...
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://ollama.com/install.ps1 | iex"
call :find_ollama
if not defined OLLAMA_EXE (
    echo Ollama install failed. Install it manually from https://ollama.com/download
    goto :fail
)

:ollama_ok
echo Ollama is ready.

rem ------------------------------------------------------------
echo.
echo [4/5] Installing Sparxer...
if exist "%SPX_DIR%\sparxer.py" copy /y "%SPX_DIR%\sparxer.py" "%SPX_DIR%\sparxer.py.bak" >nul

if exist "%~dp0sparxer.py" (
    echo Using sparxer.py from next to this installer.
    copy /y "%~dp0sparxer.py" "%SPX_DIR%\sparxer.py" >nul
    goto :downloaded
)

curl -fL --progress-bar "%SPX_URL%" -o "%SPX_DIR%\sparxer.py"
if errorlevel 1 (
    echo Failed to download sparxer.py
    goto :fail
)

:downloaded

rem ------------------------------------------------------------
echo.
echo [5/5] Creating launchers...

> "%SPX_DIR%\spx.cmd" echo @echo off
>> "%SPX_DIR%\spx.cmd" echo start "" "%VENV_DIR%\Scripts\pythonw.exe" "%SPX_DIR%\sparxer.py" %%*

powershell -NoProfile -Command "$d='%SPX_DIR%'; $p=[Environment]::GetEnvironmentVariable('Path','User'); if(-not $p){$p=''}; if(($p -split ';') -notcontains $d){[Environment]::SetEnvironmentVariable('Path',(($p.TrimEnd(';')+';'+$d).Trim(';')),'User')}"

powershell -NoProfile -Command "$w=New-Object -ComObject WScript.Shell; foreach($f in 'Desktop','Programs'){ $s=$w.CreateShortcut([Environment]::GetFolderPath($f)+'\Sparxer.lnk'); $s.TargetPath='%VENV_DIR%\Scripts\pythonw.exe'; $s.Arguments='\"%SPX_DIR%\sparxer.py\"'; $s.WorkingDirectory='%SPX_DIR%'; $s.Save() }"

echo.
echo ============================
echo    SPARXER INSTALLED
echo ============================
echo.
echo Launch it from the Desktop or Start Menu shortcut,
echo or open a NEW terminal and type:  spx
echo.
echo On first launch Sparxer starts Ollama and downloads the
echo vision model for you (about 3 GB). Progress is shown in
echo the status bar at the bottom of the window.
echo.

set "RUN_NOW=Y"
set /p "RUN_NOW=Launch Sparxer now? [Y/n] "
if /i "%RUN_NOW%"=="n" goto :end
start "" "%VENV_DIR%\Scripts\pythonw.exe" "%SPX_DIR%\sparxer.py"

:end
endlocal
exit /b 0

rem ------------------------------------------------------------
:fail
echo.
echo Installation failed. See the messages above.
pause
endlocal
exit /b 1

rem ------------------------------------------------------------
:find_python
set "PYTHON_EXE="
for /f "usebackq delims=" %%P in (`py -3 -c "import sys; print(sys.executable)" 2^>nul`) do set "PYTHON_EXE=%%P"
if defined PYTHON_EXE exit /b 0
for %%V in (313 312 314 311) do (
    if exist "%LOCALAPPDATA%\Programs\Python\Python%%V\python.exe" (
        set "PYTHON_EXE=%LOCALAPPDATA%\Programs\Python\Python%%V\python.exe"
        exit /b 0
    )
)
exit /b 1

:find_ollama
set "OLLAMA_EXE="
where ollama >nul 2>&1
if not errorlevel 1 (
    set "OLLAMA_EXE=ollama"
    exit /b 0
)
if exist "%LOCALAPPDATA%\Programs\Ollama\ollama.exe" (
    set "OLLAMA_EXE=%LOCALAPPDATA%\Programs\Ollama\ollama.exe"
    exit /b 0
)
exit /b 1
