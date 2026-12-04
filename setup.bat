@echo off
REM Safaro - one-shot project bootstrap (Windows)
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter SDK not found. Install it from https://docs.flutter.dev/get-started/install
  exit /b 1
)

call flutter create --project-name safaro --org com.example --platforms=android,ios,web .

powershell -ExecutionPolicy Bypass -File patch_android.ps1

call flutter pub get
echo.
echo Done. Run the app with:  flutter run
