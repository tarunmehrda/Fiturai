# Deploy Firestore Security Rules

To fix the permission denied error, you need to deploy the Firestore security rules to your Firebase project.

## Option 1: Using Firebase CLI (Recommended)

1. **Install Firebase CLI** (if not already installed):
   ```bash
   npm install -g firebase-tools
   ```

2. **Login to Firebase**:
   ```bash
   firebase login
   ```

3. **Initialize Firebase in your project** (if not already done):
   ```bash
   firebase init firestore
   ```

4. **Deploy the rules**:
   ```bash
   firebase deploy --only firestore:rules
   ```

## Option 2: Using Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project (fiturai2)
3. Go to **Firestore Database** in the left sidebar
4. Click on the **Rules** tab
5. Replace the existing rules with the content from `firestore.rules`
6. Click **Publish**

## Option 3: Quick Fix (Temporary)

If you want to test immediately without setting up Firebase CLI, you can temporarily allow all access by using these rules in the Firebase Console:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

**⚠️ Warning**: This allows anyone to read/write your data. Only use for testing and replace with proper rules later.

## Verify the Fix

After deploying the rules:

1. Restart your Flutter app
2. Try adding an item to the cart
3. The permission denied error should be resolved

## Next Steps

1. **Test the app** to ensure everything works
2. **Set up proper authentication** if you want to use Firebase Auth
3. **Customize the rules** based on your specific needs
4. **Remove the temporary rules** if you used Option 3

The updated code now uses Firebase Auth when available and falls back to your existing user ID system for backward compatibility. 