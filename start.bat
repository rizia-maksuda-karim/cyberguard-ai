@echo off
rem Starts the backend, the emulator and the app.
setlocal EnableDelayedExpansion
set "ROOT=%~dp0"

set "SDK=%ANDROID_HOME%"
if not defined SDK set "SDK=%LOCALAPPDATA%\Android\Sdk"
set "ADB=%SDK%\platform-tools\adb.exe"
if not exist "%ADB%" (
  echo [X] Android SDK not found in %SDK%
  echo     Install Android Studio first, or set the ANDROID_HOME variable.
  pause & exit /b 1
)
set "APK=%ROOT%app\app-debug.apk"
if not exist "%APK%" set "APK=%ROOT%app\build\app\outputs\flutter-apk\app-debug.apk"
if not exist "%ROOT%backend\venv\Scripts\python.exe" (
  echo [X] Backend is not set up. Double-click setup.bat first.
  pause & exit /b 1
)

echo [1/3] Starting backend on http://127.0.0.1:8000 ...
curl -s http://127.0.0.1:8000/health >nul 2>&1 || start "CyberGuard backend" /D "%ROOT%backend" cmd /k venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000

echo [2/3] Starting emulator ...
"%ADB%" devices | findstr /C:"emulator-" >nul
if errorlevel 1 (
  set "AVD="
  for /f "usebackq delims=" %%A in (`"%SDK%\emulator\emulator.exe" -list-avds`) do (
    echo %%A| findstr /r "^[A-Za-z0-9_.-]*$" >nul && set "AVD=%%A"
  )
  if not defined AVD (
    echo [X] No emulator found. In Android Studio open Device Manager and create one.
    pause & exit /b 1
  )
  echo Using emulator !AVD!
  start "" "%SDK%\emulator\emulator.exe" -avd !AVD!
)
"%ADB%" wait-for-device
:boot
"%ADB%" shell getprop sys.boot_completed 2>nul | findstr "1" >nul || (ping -n 4 127.0.0.1 >nul & goto boot)

echo [3/3] Installing and opening the app ...
"%ADB%" install -r "%APK%"
"%ADB%" shell input keyevent 224
"%ADB%" shell wm dismiss-keyguard
"%ADB%" shell monkey -p com.example.untitled -c android.intent.category.LAUNCHER 1 >nul 2>&1
echo.
echo Done. Keep the "CyberGuard backend" window open.
pause
