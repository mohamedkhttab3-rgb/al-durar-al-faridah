@echo off
REM Build the Android APK on Windows (requires Flutter + Android Studio installed).
cd /d "%~dp0"
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter is not installed or not in PATH. See README.
  pause
  exit /b 1
)
call flutter pub get || goto :error
call dart run tools/setup_platforms.dart || goto :error
call dart run flutter_launcher_icons || goto :error
call dart run flutter_native_splash:create || goto :error
call flutter build apk --release || goto :error
copy /Y build\app\outputs\flutter-apk\app-release.apk AlDurarAlFaridah.apk >nul
echo.
echo Done: AlDurarAlFaridah.apk is ready in this folder.
pause
exit /b 0
:error
echo.
echo Build failed. Read the messages above.
pause
exit /b 1
