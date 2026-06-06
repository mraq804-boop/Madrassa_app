# Firebase Setup Guide

This guide will help you set up Firebase for the Madrassa App.

## Prerequisites

1. A Firebase account (create one at https://firebase.google.com/)
2. Flutter CLI installed
3. Android Studio or VS Code

## Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project"
3. Enter project name: "Madrassa App"
4. Follow the setup wizard
5. Enable Google Analytics (optional)

## Step 2: Add Android App to Firebase

1. In Firebase Console, click "Add app" and select Android
2. Register your app:
   - **Package name**: `com.madrassa.app` (check `android/app/build.gradle` for exact package name)
   - **App nickname**: Madrassa App (optional)
   - **Debug signing certificate SHA-1**: (optional for now)
3. Download `google-services.json`
4. Place it in `android/app/` directory

## Step 3: Add iOS App to Firebase (Optional)

1. In Firebase Console, click "Add app" and select iOS
2. Register your app:
   - **Bundle ID**: Check `ios/Runner/Info.plist` for bundle identifier
3. Download `GoogleService-Info.plist`
4. Place it in `ios/Runner/` directory

## Step 4: Enable Firebase Services

### Firestore Database

1. In Firebase Console, go to "Firestore Database"
2. Click "Create database"
3. Start in **test mode** (for development)
4. Choose a location (closest to your users)
5. Click "Enable"

### Firebase Storage

1. In Firebase Console, go to "Storage"
2. Click "Get started"
3. Start in **test mode** (for development)
4. Choose a location (same as Firestore)
5. Click "Done"

### Firebase Authentication (Optional)

1. In Firebase Console, go to "Authentication"
2. Click "Get started"
3. Enable "Email/Password" sign-in method (if needed)

## Step 5: Install FlutterFire CLI

```bash
dart pub global activate flutterfire_cli
```

## Step 6: Configure Firebase for Flutter

Run the following command in your project root:

```bash
flutterfire configure
```

This will:
- Detect your Firebase projects
- Let you select the project
- Automatically configure both Android and iOS
- Generate `firebase_options.dart` file

## Step 7: Update main.dart

The `main.dart` file has already been updated to initialize Firebase:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MadrassaApp());
}
```

## Step 8: Install Dependencies

Run:

```bash
flutter pub get
```

## Step 9: Firestore Security Rules

Update your Firestore security rules in Firebase Console:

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

## Step 10: Storage Security Rules

Update your Storage security rules in Firebase Console:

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

## Step 11: Test the Integration

1. Run the app: `flutter run`
2. The app should connect to Firebase
3. Check Firebase Console to see if data is being created

## Troubleshooting

### Error: "FirebaseApp not initialized"

- Make sure `google-services.json` is in `android/app/`
- Run `flutter clean` and `flutter pub get`
- Restart the app

### Error: "MissingPluginException"

- Run `flutter clean`
- Delete `build/` folder
- Run `flutter pub get`
- Rebuild the app

### Error: "PlatformException"

- Check if Firebase services are enabled in Firebase Console
- Verify security rules are set correctly
- Check internet connection

## Data Structure

The app uses the following Firestore collections:

### mosques
```
{
  name: string,
  established: string,
  address: string,
  area: string,
  foundingMembers: array<string>,
  departments: array<string>,
  imageUrl: string?,
  createdAt: timestamp,
  updatedAt: timestamp
}
```

### faculty
```
{
  name: string,
  fatherName: string,
  idCardNumber: string,
  department: string,
  grade: string,
  type: 'teaching' | 'non-teaching',
  responsibility: string?,
  profileImageUrl: string?,
  dateOfBirth: timestamp?,
  nationality: string?,
  gender: string?,
  domicile: string?,
  maritalStatus: string?,
  permanentAddress: string?,
  mobileNumber: string?,
  whatsappNumber: string?,
  createdAt: timestamp,
  updatedAt: timestamp
}
```

### students
```
{
  name: string,
  fatherName: string,
  admissionNumber: string,
  admissionDate: timestamp,
  department: string,
  classSection: string,
  dateOfBirth: timestamp?,
  bFormNumber: string?,
  contactNumber: string?,
  whatsappNumber: string?,
  address: string?,
  distanceFromInstitution: string?,
  gender: string?,
  halqa: string?,
  isPresent: boolean,
  parentInfo: map?,
  educationalInfo: map?,
  status: 'active' | 'leave' | 'pass_out',
  createdAt: timestamp,
  updatedAt: timestamp
}
```

## Next Steps

1. Set up proper authentication
2. Implement user roles and permissions
3. Add real-time listeners for live updates
4. Implement offline persistence
5. Add data validation and error handling
