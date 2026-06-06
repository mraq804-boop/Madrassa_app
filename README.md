# Madrassa App

A modern Flutter application for Madrassa management and Islamic learning.

## Features

- 🕌 Beautiful and modern UI
- 📖 Quran learning section
- 🎓 Class schedules
- 📝 Assignment tracking
- 👤 User profile
- 📅 Events calendar
- 📊 Progress tracking

## Getting Started

### Prerequisites

- Flutter SDK (3.0.0 or higher)
- Dart SDK
- Android Studio / Xcode (for mobile development)
- VS Code or Android Studio (recommended IDEs)

### Installation

1. **Install Flutter** (if not already installed):
   - Visit [flutter.dev](https://flutter.dev/docs/get-started/install)
   - Follow the installation guide for your operating system

2. **Clone or navigate to the project**:
   ```bash
   cd madrassa_app
   ```

3. **Install dependencies**:
   ```bash
   flutter pub get
   ```

4. **Run the app**:
   ```bash
   flutter run
   ```

### Project Structure

```
madrassa_app/
├── lib/
│   ├── main.dart              # App entry point
│   ├── screens/
│   │   └── home_screen.dart   # Main home screen
│   └── widgets/
│       └── feature_card.dart # Reusable feature card widget
├── android/                   # Android platform files
├── ios/                       # iOS platform files
├── web/                       # Web platform files
└── pubspec.yaml              # Dependencies and configuration
```

## Development

### Running on Different Platforms

- **Android**: `flutter run`
- **iOS**: `flutter run` (requires macOS)
- **Web**: `flutter run -d chrome`
- **Windows**: `flutter run -d windows`
- **Linux**: `flutter run -d linux`
- **macOS**: `flutter run -d macos`

### Building for Release

- **Android APK**: `flutter build apk`
- **Android App Bundle**: `flutter build appbundle`
- **iOS**: `flutter build ios`
- **Web**: `flutter build web`

## Dependencies

- `flutter`: Flutter SDK
- `google_fonts`: Beautiful typography
- `cupertino_icons`: iOS-style icons

## Contributing

Feel free to contribute to this project by submitting issues or pull requests.

## License

This project is open source and available for educational purposes.
