@echo off
echo Building Fiturai APK...
echo.

REM Clean and get dependencies
echo Cleaning project...
flutter clean
echo.

echo Getting dependencies...
flutter pub get
echo.

REM Build debug APK
echo Building debug APK...
flutter build apk --debug
echo.

REM Build release APK
echo Building release APK...
flutter build apk --release
echo.

echo APK files created successfully!
echo.
echo Debug APKs:
echo - app-arm64-v8a-debug.apk (83MB)
echo - app-armeabi-v7a-debug.apk (66MB) 
echo - app-x86_64-debug.apk (72MB)
echo.
echo Release APKs:
echo - app-arm64-v8a-release.apk (26MB)
echo - app-armeabi-v7a-release.apk (24MB)
echo - app-x86_64-release.apk (27MB)
echo.
echo Location: build\app\outputs\flutter-apk\
echo.

pause 