@echo off
title iPhone Simulator
cd /d "%~dp0"
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter is not installed or not in PATH.
  echo Get it from https://docs.flutter.dev/get-started/install/windows and run this again.
  pause
  exit /b 1
)
pushd ..
call flutter pub get || goto failed
popd
call dart tool\prepare.dart || goto failed
echo.
echo The simulator opens in Chrome. Save a change in ..\lib, then press r here to see it.
echo.
call flutter run -d chrome --no-web-resources-cdn --dart-define=IPHONE_SIM=true
if errorlevel 1 goto failed
exit /b 0
:failed
echo.
echo Something went wrong. The message above says what.
pause
exit /b 1
