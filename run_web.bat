@echo off
echo Starting Fiturai App on Web Browser...
echo.

REM Clean and get dependencies
echo Cleaning project...
flutter clean
echo.

echo Getting dependencies...
flutter pub get
echo.

REM Run on Chrome web browser
echo Starting app on Chrome...
flutter run -d chrome

pause 