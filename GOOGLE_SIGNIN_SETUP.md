# Google Sign-In Setup Guide

This guide will help you fix Google Sign-In issues in your Flutter app.

## Common Issues

1. **SHA-1 Fingerprint Missing** - Most common issue
2. **Google Sign-In not enabled in Firebase**
3. **OAuth client not configured**
4. **Network/Configuration errors**

## Step 1: Get SHA-1 Fingerprint

### For Debug Build:

**Windows (PowerShell):**
```powershell
cd android
.\gradlew signingReport
```

Look for the SHA-1 fingerprint in the output. It will look like:
```
SHA1: AB:CD:EF:12:34:56:78:90:AB:CD:EF:12:34:56:78:90:AB:CD:EF:12
```

**Alternative method (if gradlew doesn't work):**
```powershell
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

### For Release Build:

If you have a release keystore:
```powershell
keytool -list -v -keystore "path\to\your\keystore.jks" -alias your-key-alias
```

## Step 2: Add SHA-1 to Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **madrassa-app-ee8f5**
3. Go to **Project Settings** (gear icon)
4. Scroll down to **Your apps** section
5. Click on your **Android app** (com.madrassa.app)
6. Click **Add fingerprint**
7. Paste your SHA-1 fingerprint
8. Click **Save**

**Important:** You need to add BOTH:
- Debug SHA-1 (for development)
- Release SHA-1 (for production)

## Step 3: Enable Google Sign-In in Firebase

1. In Firebase Console, go to **Authentication**
2. Click **Get started** (if not already enabled)
3. Go to **Sign-in method** tab
4. Click on **Google**
5. Toggle **Enable**
6. Enter your **Support email** (your email)
7. Click **Save**

## Step 4: Download Updated google-services.json

After adding SHA-1:

1. In Firebase Console → Project Settings
2. Scroll to **Your apps** → Android app
3. Click **Download google-services.json**
4. Replace the existing file in `android/app/google-services.json`

## Step 5: Verify Configuration

Check that `google-services.json` contains OAuth client:

```json
{
  "oauth_client": [
    {
      "client_id": "YOUR_CLIENT_ID.apps.googleusercontent.com",
      "client_type": 3
    },
    {
      "client_id": "YOUR_CLIENT_ID_WEB.apps.googleusercontent.com",
      "client_type": 1
    }
  ]
}
```

## Step 6: Rebuild the App

```bash
flutter clean
flutter pub get
flutter run
```

## Troubleshooting

### Error: "PlatformException(12500, ...)"

**Solution:** SHA-1 fingerprint is missing or incorrect
- Add SHA-1 to Firebase Console
- Download new google-services.json
- Rebuild app

### Error: "API not configured"

**Solution:** Google Sign-In not enabled in Firebase
- Enable Google Sign-In in Firebase Authentication
- Wait a few minutes for changes to propagate

### Error: "Developer Error"

**Solution:** OAuth client configuration issue
- Check that SHA-1 is added correctly
- Verify google-services.json is in correct location
- Ensure package name matches: `com.madrassa.app`

### Error: "Network Error"

**Solution:** Internet connection or Firebase connectivity
- Check internet connection
- Verify Firebase project is active
- Check Firebase Console for any service issues

### Error: "Sign-in canceled"

**Solution:** User canceled the sign-in (not an error)
- This is normal if user closes the Google Sign-In dialog

## Quick Test

After setup, test Google Sign-In:

1. Run the app
2. Click "Continue with Google"
3. Select a Google account
4. Grant permissions
5. Should navigate to dashboard

## Verification Checklist

- [ ] SHA-1 fingerprint added to Firebase Console
- [ ] Google Sign-In enabled in Firebase Authentication
- [ ] Updated google-services.json downloaded and placed correctly
- [ ] App rebuilt after configuration changes
- [ ] Internet connection is active
- [ ] Firebase project is active and billing enabled (if required)

## Need Help?

If Google Sign-In still doesn't work:

1. Check the console logs for detailed error messages
2. Verify all steps above are completed
3. Try signing out and signing in again
4. Clear app data and try again
5. Check Firebase Console → Authentication → Users to see if sign-in is working

## Alternative: Test Without SHA-1 (Limited)

For testing only, you can use email/password authentication which doesn't require SHA-1. However, Google Sign-In requires SHA-1 for production use.
