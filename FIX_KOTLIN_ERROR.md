# Fix Kotlin Compilation Error

This error is caused by corrupted Kotlin incremental compilation caches. Follow these steps to fix it:

## Solution 1: Clean Build (Recommended)

### Step 1: Delete Build Folders

Manually delete these folders:
- `madrassa_app/build/`
- `madrassa_app/android/build/`
- `madrassa_app/android/app/build/`
- `madrassa_app/android/.gradle/` (if exists)

### Step 2: Delete Kotlin Caches

Delete all `.kotlin` folders in:
- `madrassa_app/build/` (if exists)
- `madrassa_app/android/` (search for any `.kotlin` folders)

### Step 3: Clean Gradle

Open terminal in `madrassa_app/android/` and run:
```bash
gradlew clean
```

Or if you have Gradle in PATH:
```bash
cd android
gradle clean
cd ..
```

### Step 4: Clean Flutter

Run (if Flutter is in PATH):
```bash
flutter clean
flutter pub get
```

### Step 5: Rebuild

```bash
flutter run
```

## Solution 2: Invalidate Caches (Android Studio)

If using Android Studio:

1. **File** → **Invalidate Caches / Restart**
2. Select **Invalidate and Restart**
3. Wait for Android Studio to restart
4. Rebuild the project

## Solution 3: Manual Cache Deletion

### Windows PowerShell (Run as Administrator)

```powershell
cd D:\Projects\madrassa_app

# Delete build folders
Remove-Item -Recurse -Force build -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force android\build -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force android\app\build -ErrorAction SilentlyContinue

# Delete Kotlin caches
Get-ChildItem -Path . -Recurse -Filter ".kotlin" -Directory | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
Get-ChildItem -Path . -Recurse -Filter "kotlin" -Directory | Where-Object { $_.FullName -like "*compileDebugKotlin*" } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

# Clean Gradle
cd android
.\gradlew clean
cd ..
```

## Solution 4: Disable Incremental Compilation (Temporary)

If the above doesn't work, you can temporarily disable incremental compilation:

Edit `android/gradle.properties` and add:
```properties
kotlin.incremental=false
```

Then rebuild the project.

## Why This Happens

This error occurs when:
1. Kotlin incremental compilation cache gets corrupted
2. Files are moved between different drive roots (C: vs D:)
3. Build process is interrupted
4. Multiple build processes run simultaneously

## Prevention

1. Always use `flutter clean` before major changes
2. Don't interrupt build processes
3. Keep project on the same drive
4. Close other IDEs/build processes when building

## After Fixing

Once fixed, the app should build successfully. If you still see errors:
1. Check that `google-services.json` is in `android/app/`
2. Verify Firebase configuration in `firebase_options.dart`
3. Ensure all dependencies are installed: `flutter pub get`
