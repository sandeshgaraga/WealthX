@echo off
cd /d "%~dp0"
pushd ..
call flutter pub get || goto failed
popd
call dart tool\prepare.dart || goto failed
call flutter build web --release --no-tree-shake-icons --no-web-resources-cdn --no-wasm-dry-run --dart-define=IPHONE_SIM=true || goto failed
call dart tool\pack.dart || goto failed
echo The file is in the build folder.
pause
exit /b 0
:failed
echo Something went wrong. The message above says what.
pause
exit /b 1
