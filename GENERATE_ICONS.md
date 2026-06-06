# Generating Launcher Icons

The app currently uses a simple vector drawable icon. To generate proper launcher icons for all Android densities, you have two options:

## Option 1: Using flutter_launcher_icons (Recommended)

1. Add the package to `pubspec.yaml`:
```yaml
dev_dependencies:
  flutter_launcher_icons: ^0.13.1
```

2. Configure it in `pubspec.yaml`:
```yaml
flutter_launcher_icons:
  android: true
  ios: false
  image_path: "assets/icon/icon.png"  # Create a 1024x1024 PNG icon
  adaptive_icon_background: "#2E7D32"
  adaptive_icon_foreground: "assets/icon/foreground.png"
```

3. Run:
```bash
flutter pub get
flutter pub run flutter_launcher_icons
```

## Option 2: Using Flutter's built-in command

Run this command in the project root:
```bash
flutter create --platforms=android .
```

This will regenerate the Android platform files with default launcher icons.

## Option 3: Manual creation

Create PNG icons in the following directories:
- `android/app/src/main/res/mipmap-mdpi/ic_launcher.png` (48x48)
- `android/app/src/main/res/mipmap-hdpi/ic_launcher.png` (72x72)
- `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png` (96x96)
- `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png` (144x144)
- `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` (192x192)

And for adaptive icons (Android 8.0+):
- `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` (already created)
- Foreground icons in each density folder: `ic_launcher_foreground.png`
