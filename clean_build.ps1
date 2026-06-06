# PowerShell script to clean Flutter build and Kotlin caches
Write-Host "Cleaning Flutter build..." -ForegroundColor Green
flutter clean

Write-Host "Removing build directories..." -ForegroundColor Green
if (Test-Path "build") {
    Remove-Item -Recurse -Force "build"
}
if (Test-Path "android\build") {
    Remove-Item -Recurse -Force "android\build"
}
if (Test-Path "android\app\build") {
    Remove-Item -Recurse -Force "android\app\build"
}

Write-Host "Removing Kotlin caches..." -ForegroundColor Green
Get-ChildItem -Path "android" -Recurse -Filter ".kotlin" -Directory | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Get-ChildItem -Path "build" -Recurse -Filter "kotlin" -Directory | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "Cleaning Gradle cache..." -ForegroundColor Green
cd android
.\gradlew clean
cd ..

Write-Host "Getting Flutter packages..." -ForegroundColor Green
flutter pub get

Write-Host "Clean completed! You can now run: flutter run" -ForegroundColor Green
