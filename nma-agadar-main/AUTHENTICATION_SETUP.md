# Firebase Authentication Setup Guide

## What's Included

This Firebase authentication system includes:
- ✅ Email/Password registration and login
- ✅ Admin and User roles
- ✅ User profile management
- ✅ Firestore data storage
- ✅ Session persistence
- ✅ Secure Firestore rules

## Files Created

### Services
- **`lib/services/auth_service.dart`** - Handles all authentication logic
  - Sign up with email/password
  - Sign in with email/password
  - Sign out
  - User role management (admin/user)

### Models
- **`lib/models/user_model.dart`** - User data model
  - Stores: uid, email, displayName, role, createdAt
  - Converts to/from Firestore

### Screens
- **`lib/screens/login_screen.dart`** - Login page (UPDATED)
  - Email/password fields
  - Sign up navigation
  - Firebase authentication

- **`lib/screens/signup_screen.dart`** - Sign up page (NEW)
  - Full name, email, password fields
  - Admin checkbox
  - Account creation

- **`lib/screens/home_screen.dart`** - Home page (NEW)
  - User profile display
  - Admin panel (for admins only)
  - Sign out button

## How to Use

### 1. Test Account Creation
1. Open the app and go to Sign Up
2. Fill in your details
3. Check "Register as Admin" if you want admin access
4. Click "Create Account"

### 2. Test Login
1. Return to Login screen
2. Enter your email/password
3. Click "Sign In"

### 3. Admin Features
- Admin users see an "Admin Panel" with:
  - Manage Users
  - App Settings
  - Analytics

Regular users only see their profile info.

## Database Structure

Your Firestore users collection will look like:

```
users/
  └── {userId}
      ├── uid: "user-id-123"
      ├── email: "user@example.com"
      ├── displayName: "John Doe"
      ├── role: "admin" or "user"
      └── createdAt: "2026-02-15T..."
```

## Security Rules

1. Go to Firebase Console
2. Firestore Database > Rules
3. Copy the rules from `firestore_rules.txt` in the project root
4. Paste and deploy

These rules ensure:
- Users can only read their own data
- Admins can read all users
- Only authenticated users can create accounts

## Test Credentials

Create test accounts:
- **Admin**: admin@test.com / password123 (check admin box)
- **User**: user@test.com / password123 (uncheck admin box)

## Next Steps

To extend the authentication:
1. **Google Sign-up**: Add `google_signin` package
2. **Phone Authentication**: Add phone auth to Firebase
3. **Password Reset**: Implement forgot password flow
4. **Profile Updates**: Add ability to edit user profile
5. **Delete Account**: Add account deletion feature

## Troubleshooting

### "User creation failed"
- Check Firebase project is active
- Verify Authentication is enabled in Firebase Console

### "Sign in failed"
- Check email/password are correct
- Verify user exists in Firestore
- Check Firestore security rules

### Emails not verified
- Add email verification in `auth_service.dart`
- Call `firebaseUser.sendEmailVerification()`
