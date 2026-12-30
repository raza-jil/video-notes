@echo off
REM ===== Video to Notes backend (Windows) =====
REM Everything big (models, pip cache) is stored on D: because C: is full.
REM Change D: to another drive letter if needed.

set DRIVE=D:
set HF_HOME=%DRIVE%\video_notes_cache\huggingface
set PIP_CACHE_DIR=%DRIVE%\video_notes_cache\pip
set TEMP=%DRIVE%\video_notes_cache\temp
set TMP=%DRIVE%\video_notes_cache\temp
if not exist "%TEMP%" mkdir "%TEMP%"

REM ---- settings you may change ----
REM small = fast, ok for English. medium / large-v3 = much better Urdu (slower, needs more RAM).
set WHISPER_MODEL=small
REM set ANTHROPIC_API_KEY=your-key-here   (optional: better notes and Urdu)
REM For links that ask to sign in: log in to the site in Firefox on this PC (already switched on below)
set YTDLP_BROWSER=firefox

cd /d "%~dp0"

echo [1/4] Looking for a supported Python (3.10 - 3.12)...
set PYEXE=
for %%V in (3.12 3.11 3.10) do (
  if not defined PYEXE (
    py -%%V --version >nul 2>nul && set PYEXE=py -%%V
  )
)
if not defined PYEXE (
  python -c "import sys; sys.exit(0 if (3,10) <= sys.version_info[:2] <= (3,12) else 1)" >nul 2>nul
  if not errorlevel 1 set PYEXE=python
)
if not defined PYEXE (
  echo ERROR: No supported Python found. The AI packages need Python 3.10, 3.11 or 3.12.
  echo Install Python 3.12 ^(you can keep your newer Python^). In a new Command Prompt run:
  echo     winget install Python.Python.3.12
  echo or download it from python.org. Then close this window and run start_backend.bat again.
  pause
  exit /b 1
)
%PYEXE% --version

echo [2/4] Checking ffmpeg...
ffmpeg -version >nul 2>nul
if errorlevel 1 (
  echo ERROR: ffmpeg is not installed or not in PATH. Run:  winget install ffmpeg   then reopen this window.
  pause
  exit /b 1
)

echo [3/4] Preparing packages...
if not exist venv\installed.ok (
  if exist venv rmdir /s /q venv
  echo First run: installing packages. This can take 10-15 minutes. Do not close this window.
  %PYEXE% -m venv venv
  call venv\Scripts\activate
  python -m pip install --upgrade pip
  pip install -r requirements.txt
  if errorlevel 1 (
    echo.
    echo ERROR: package installation failed. Copy the red lines above and send them to your helper.
    rmdir /s /q venv
    pause
    exit /b 1
  )
  echo ok> venv\installed.ok
) else (
  call venv\Scripts\activate
)

echo Updating the video-link downloader ^(yt-dlp^)...
pip install -U "yt-dlp[default]" >nul 2>nul

echo [4/4] Linking the USB phone...
set ADB=adb
where adb >nul 2>nul
if errorlevel 1 set ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe
"%ADB%" reverse tcp:8000 tcp:8000 >nul 2>nul
if errorlevel 1 (
  echo NOTE: no USB phone linked. Plug in the phone and run this file again, or use the Wi-Fi address below.
) else (
  echo USB phone linked. The app will find the server automatically.
)

echo.
echo Starting server. Keep this window open while you use the app.
uvicorn app:app --host 0.0.0.0 --port 8000
echo.
echo The server stopped. Read the lines above for the reason.
pause
