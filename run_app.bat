@echo off
echo Starting Fiturai App...
echo.

REM Clean and get dependencies
echo Cleaning project...
flutter clean
echo.

echo Getting dependencies...
flutter pub get
echo.

REM Run on Windows
echo Starting app on Windows...
flutter run -d windows

pause 