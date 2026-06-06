# Firebase Authentication Troubleshooting Guide

## Common Issues and Solutions

### 1. Email/Password Authentication Not Working

#### Check Firebase Console Settings:
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Navigate to **Authentication** > **Sign-in method**
4. Ensure **Email/Password** is enabled
5. Click on **Email/Password** and make sure it's turned ON

#### Common Error Messages:

**"user-not-found"**
- The email address is not registered
- Solution: Register the user first or use a different email

**"wrong-password"**
- The password is incorrect
- Solution: Check the password or use "Forgot Password" to reset

**"invalid-email"**
- The email format is invalid
- Solution: Enter a valid email address (e.g., user@example.com)

**"user-disabled"**
- The account has been disabled by an administrator
- Solution: Contact support or enable the account in Firebase Console

**"too-many-requests"**
- Too many failed login attempts
- Solution: Wait a few minutes before trying again

**"operation-not-allowed"**
- Email/password authentication is not enabled in Firebase Console
- Solution: Enable Email/Password in Firebase Console > Authentication > Sign-in method

**"network-request-failed"**
- No internet connection or network issues
- Solution: Check your internet connection

**"invalid-credential"**
- The email or password is incorrect
- Solution: Verify your credentials

### 2. Firebase Not Initialized

If you see errors about Firebase not being initialized:

1. Check `firebase_options.dart` has correct configuration
2. Ensure `Firebase.initializeApp()` is called in `main.dart`
3. Verify your `google-services.json` (Android) or `GoogleService-Info.plist` (iOS) is properly configured

### 3. Testing Authentication

#### Create a Test User:
1. Go to Firebase Console > Authentication > Users
2. Click "Add user"
3. Enter email and password
4. Use these credentials to test login

#### Or Register via App:
1. Use the "Sign Up" button in the login screen
2. Fill in the registration form
3. After registration, you can log in with those credentials

### 4. Debug Steps

1. **Check Console Logs**: Look for error messages in the debug console
2. **Verify Firebase Project**: Ensure you're using the correct Firebase project
3. **Check Internet Connection**: Ensure device has internet access
4. **Verify Email Format**: Use a valid email format
5. **Check Password Requirements**: Minimum 6 characters

### 5. Enable Debug Logging

The app already includes debug logging. Check your console for messages like:
- "Starting Google Sign-In..."
- "User document does not exist, creating new one..."
- "Error signing in: ..."

### 6. Reset Password

If you forgot your password:
1. Click "Forgot Password?" on the login screen
2. Enter your email address
3. Check your email for the reset link
4. Follow the instructions to reset your password

### 7. Common Configuration Issues

#### Android:
- Ensure `google-services.json` is in `android/app/`
- Check `build.gradle` has Google Services plugin
- Verify package name matches Firebase project

#### iOS:
- Ensure `GoogleService-Info.plist` is in `ios/Runner/`
- Check bundle identifier matches Firebase project

### 8. Still Having Issues?

1. Check Firebase Console for any error messages
2. Verify your Firebase project is active
3. Ensure billing is enabled (if required)
4. Check Firebase status page for service outages
5. Review the error details shown in the app's error dialog
