# Manual Firebase Setup Guide

Since Flutter/Dart is not in your PATH, follow these manual steps to set up Firebase.

## Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project"
3. Enter project name: "Madrassa App"
4. Follow the setup wizard
5. Enable Google Analytics (optional)

## Step 2: Add Android App

1. In Firebase Console, click the Android icon (or "Add app" → Android)
2. Register your app:
   - **Package name**: `com.madrassa.app` (check `android/app/build.gradle` to confirm)
   - **App nickname**: Madrassa App (optional)
3. Click "Register app"
4. Download `google-services.json`
5. **Place the file in**: `madrassa_app/android/app/google-services.json`

## Step 3: Get Firebase Configuration Values

1. In Firebase Console, go to Project Settings (gear icon)
2. Scroll down to "Your apps" section
3. Click on your Android app
4. You'll see configuration values like:
   - `apiKey`
   - `appId` (applicationId)
   - `messagingSenderId`
   - `projectId`
   - `storageBucket`

## Step 4: Update firebase_options.dart

Open `madrassa_app/lib/firebase_options.dart` and replace the placeholder values:

### For Android section:
```dart
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'YOUR_ACTUAL_API_KEY',           // From google-services.json or Firebase Console
  appId: 'YOUR_ACTUAL_APP_ID',             // From google-services.json
  messagingSenderId: 'YOUR_SENDER_ID',      // From google-services.json
  projectId: 'YOUR_PROJECT_ID',            // From google-services.json
  storageBucket: 'YOUR_PROJECT_ID.appspot.com',
);
```

### How to get values from google-services.json:

Open `android/app/google-services.json` and find:

```json
{
  "project_info": {
    "project_id": "your-project-id",
    "storage_bucket": "your-project-id.appspot.com"
  },
  "client": [
    {
      "client_info": {
        "android_client_info": {
          "package_name": "com.madrassa.app"
        }
      },
      "oauth_client": [...],
      "api_key": [
        {
          "current_key": "YOUR_API_KEY"
        }
      ],
      "services": {
        "appinvite_service": {
          "other_platform_oauth_client": [
            {
              "client_id": "YOUR_CLIENT_ID",
              "client_type": 3
            }
          ]
        }
      }
    }
  ]
}
```

Extract:
- `project_id` → `projectId`
- `storage_bucket` → `storageBucket`
- `api_key[0].current_key` → `apiKey`
- `client[0].client_info.mobilesdk_app_id` → `appId`
- `project_info.project_number` → `messagingSenderId`

## Step 5: Enable Firebase Services

### Firestore Database

1. In Firebase Console, go to "Firestore Database"
2. Click "Create database"
3. Start in **test mode** (for development)
4. Choose a location
5. Click "Enable"

### Firebase Storage

1. In Firebase Console, go to "Storage"
2. Click "Get started"
3. Start in **test mode**
4. Choose a location
5. Click "Done"

## Step 6: Update Security Rules

### Firestore Rules

Go to Firestore Database → Rules tab:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Mosques collection
    match /mosques/{mosqueId} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    
    // Faculty collection
    match /faculty/{facultyId} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    
    // Students collection
    match /students/{studentId} {
      allow read: if true;
      allow write: if request.auth != null;
    }
  }
}
```

### Storage Rules

Go to Storage → Rules tab:

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /profiles/{allPaths=**} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    
    match /mosques/{allPaths=**} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    
    match /documents/{allPaths=**} {
      allow read: if true;
      allow write: if request.auth != null;
    }
  }
}
```

## Step 7: Verify Setup

1. Make sure `google-services.json` is in `android/app/`
2. Make sure `firebase_options.dart` has correct values
3. Run:
   ```bash
   flutter pub get
   flutter clean
   flutter run
   ```

## Alternative: Use FlutterFire CLI (if Flutter is in PATH)

If you add Flutter to PATH, you can use:

```bash
# Add Flutter to PATH first, then:
dart pub global activate flutterfire_cli
flutterfire configure
```

This will automatically generate `firebase_options.dart` with correct values.

## Troubleshooting

### Error: "FirebaseApp not initialized"
- Check that `google-services.json` is in `android/app/`
- Verify `firebase_options.dart` has correct values
- Run `flutter clean` and rebuild

### Error: "MissingPluginException"
- Run `flutter clean`
- Delete `build/` folder
- Run `flutter pub get`
- Rebuild the app

### Error: "PlatformException"
- Check Firebase services are enabled in Console
- Verify security rules are set
- Check internet connection

## Quick Reference

**File locations:**
- `google-services.json` → `android/app/google-services.json`
- `firebase_options.dart` → `lib/firebase_options.dart`

**Key values needed:**
- `apiKey` - From google-services.json
- `appId` - From google-services.json (mobilesdk_app_id)
- `messagingSenderId` - From google-services.json (project_number)
- `projectId` - From google-services.json
- `storageBucket` - Usually `{projectId}.appspot.com`
