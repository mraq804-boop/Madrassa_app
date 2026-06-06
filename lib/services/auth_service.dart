import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  GoogleSignIn? _googleSignInInstance;
  GoogleSignIn get _googleSignIn => _googleSignInInstance ??=
      GoogleSignIn(scopes: ['email', 'profile']);

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get current user model
  Future<UserModel?> getCurrentUserModel() async {
    final user = currentUser;
    if (user == null) {
      print('No current user in Firebase Auth');
      return null;
    }

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        if (doc.data() != null) {
          try {
            final userData = doc.data()! as Map<String, dynamic>;
            print('getCurrentUserModel: User document data: $userData');
            print('getCurrentUserModel: User role from Firestore: ${userData['role']}');
            final userModel = UserModel.fromMap(userData);
            print('getCurrentUserModel: User model created - Role: ${userModel.role}, isAdmin: ${userModel.isAdmin}');
            return userModel;
          } catch (e) {
            print('Error parsing user document: $e');
            // Return a basic user model from Firebase Auth if parsing fails
            return UserModel(
              id: user.uid,
              email: user.email ?? '',
              displayName: user.displayName ?? user.email?.split('@')[0] ?? 'User',
              photoUrl: user.photoURL,
              role: UserRole.madrassa,
              createdAt: DateTime.now(),
              lastLoginAt: DateTime.now(),
            );
          }
        } else {
          print('User document exists but data is null');
          // Create user model from Firebase Auth
          final newUser = UserModel(
            id: user.uid,
            email: user.email ?? '',
            displayName: user.displayName ?? user.email?.split('@')[0] ?? 'User',
            photoUrl: user.photoURL,
            role: UserRole.madrassa,
            createdAt: DateTime.now(),
            lastLoginAt: DateTime.now(),
          );
          // Try to save it
          try {
            await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
          } catch (e) {
            print('Error saving user model: $e');
          }
          return newUser;
        }
      } else {
        print('User document does not exist in Firestore');
        // Create user model from Firebase Auth
        final newUser = UserModel(
          id: user.uid,
          email: user.email ?? '',
          displayName: user.displayName ?? user.email?.split('@')[0] ?? 'User',
          photoUrl: user.photoURL,
          role: UserRole.madrassa,
          createdAt: DateTime.now(),
          lastLoginAt: DateTime.now(),
        );
        // Try to save it
        try {
          await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
          print('Created user document in Firestore');
        } catch (e) {
          print('Error creating user document: $e');
        }
        return newUser;
      }
    } catch (e) {
      print('Error getting user model: $e');
      // Return a basic user model from Firebase Auth as fallback
      return UserModel(
        id: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? user.email?.split('@')[0] ?? 'User',
        photoUrl: user.photoURL,
        role: UserRole.madrassa,
        createdAt: DateTime.now(),
        lastLoginAt: DateTime.now(),
      );
    }
  }

  // Sign in with email and password
  Future<UserModel?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        final userId = userCredential.user!.uid;
        final userDoc = await _firestore.collection('users').doc(userId).get();
        
        // If user document doesn't exist, create it
        if (!userDoc.exists) {
          print('User document does not exist, creating new one...');
          final newUser = UserModel(
            id: userId,
            email: email,
            displayName: userCredential.user!.displayName ?? email.split('@')[0],
            photoUrl: userCredential.user!.photoURL,
            role: UserRole.madrassa, // Default role
            createdAt: DateTime.now(),
            lastLoginAt: DateTime.now(),
          );
          try {
            await _firestore.collection('users').doc(userId).set(newUser.toMap());
            print('User document created successfully');
            return newUser;
          } catch (e) {
            print('Error creating user document: $e');
            // Still return the user model even if Firestore write fails
            return newUser;
          }
        } else {
          // User document exists, update last login and return
          print('User document exists, updating last login...');
          try {
            await _firestore.collection('users').doc(userId).update({
              'lastLoginAt': FieldValue.serverTimestamp(),
            });
          } catch (e) {
            print('Error updating last login (non-critical): $e');
          }
          
          // Get user model
          if (userDoc.data() != null) {
            try {
              final userData = userDoc.data()! as Map<String, dynamic>;
              print('User document data: $userData');
              print('User role from Firestore: ${userData['role']}');
              final userModel = UserModel.fromMap(userData);
              print('User model retrieved successfully - Role: ${userModel.role}, isAdmin: ${userModel.isAdmin}');
              return userModel;
            } catch (e) {
              print('Error parsing user document: $e');
              // If parsing fails, create a new user model from Firebase Auth data
              return UserModel(
                id: userId,
                email: email,
                displayName: userCredential.user!.displayName ?? email.split('@')[0],
                photoUrl: userCredential.user!.photoURL,
                role: UserRole.madrassa,
                createdAt: DateTime.now(),
                lastLoginAt: DateTime.now(),
              );
            }
          } else {
            print('User document data is null, creating new user model...');
            // Document exists but data is null, create user model
            final newUser = UserModel(
              id: userId,
              email: email,
              displayName: userCredential.user!.displayName ?? email.split('@')[0],
              photoUrl: userCredential.user!.photoURL,
              role: UserRole.madrassa,
              createdAt: DateTime.now(),
              lastLoginAt: DateTime.now(),
            );
            // Try to save it
            try {
              await _firestore.collection('users').doc(userId).set(newUser.toMap());
            } catch (e) {
              print('Error saving user model: $e');
            }
            return newUser;
          }
        }
      }
      print('User credential is null');
      return null;
    } catch (e) {
      print('Error signing in: $e');
      rethrow;
    }
  }

  // Sign in with Google
  Future<UserModel?> signInWithGoogle() async {
    try {
      print('Starting Google Sign-In...');
      
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        print('Google Sign-In was canceled by user');
        // User canceled the sign-in
        return null;
      }

      print('Google user obtained: ${googleUser.email}');

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      if (googleAuth.idToken == null) {
        throw Exception('Failed to get ID token from Google');
      }

      print('Google authentication obtained');

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      print('Credential created, signing in to Firebase...');

      // Sign in to Firebase with the Google credential
      final userCredential = await _auth.signInWithCredential(credential);

      if (userCredential.user != null) {
        print('Firebase sign-in successful: ${userCredential.user!.uid}');
        
        // Check if user exists in Firestore
        final userDoc = await _firestore.collection('users').doc(userCredential.user!.uid).get();

        if (!userDoc.exists) {
          print('User document does not exist, creating new one...');
          // Create new user document
          final newUser = UserModel(
            id: userCredential.user!.uid,
            email: userCredential.user!.email ?? '',
            displayName: userCredential.user!.displayName ?? googleUser.displayName,
            photoUrl: userCredential.user!.photoURL ?? googleUser.photoUrl,
            role: UserRole.madrassa, // Default role
            createdAt: DateTime.now(),
            lastLoginAt: DateTime.now(),
          );

          try {
            await _firestore.collection('users').doc(newUser.id).set(newUser.toMap());
            print('User document created successfully');
          } catch (e) {
            print('Error creating user document: $e');
            // Still return user even if Firestore fails
          }
          return newUser;
        } else {
          print('User document exists, updating last login...');
          // Update last login
          try {
            await _firestore.collection('users').doc(userCredential.user!.uid).update({
              'lastLoginAt': FieldValue.serverTimestamp(),
            });
          } catch (e) {
            print('Error updating last login: $e');
          }
          
          if (userDoc.data() != null) {
            try {
              final userData = userDoc.data()! as Map<String, dynamic>;
              print('User document data: $userData');
              print('User role from Firestore: ${userData['role']}');
              final userModel = UserModel.fromMap(userData);
              print('User model retrieved successfully - Role: ${userModel.role}, isAdmin: ${userModel.isAdmin}');
              return userModel;
            } catch (e) {
              print('Error parsing user document: $e');
              // Return user model from Firebase Auth if parsing fails
              return UserModel(
                id: userCredential.user!.uid,
                email: userCredential.user!.email ?? '',
                displayName: userCredential.user!.displayName ?? googleUser.displayName,
                photoUrl: userCredential.user!.photoURL ?? googleUser.photoUrl,
                role: UserRole.madrassa,
                createdAt: DateTime.now(),
                lastLoginAt: DateTime.now(),
              );
            }
          } else {
            print('User document data is null, creating user model from Firebase Auth...');
            // If data is null, create a new user model
            final newUser = UserModel(
              id: userCredential.user!.uid,
              email: userCredential.user!.email ?? '',
              displayName: userCredential.user!.displayName ?? googleUser.displayName,
              photoUrl: userCredential.user!.photoURL ?? googleUser.photoUrl,
              role: UserRole.madrassa,
              createdAt: DateTime.now(),
              lastLoginAt: DateTime.now(),
            );
            // Try to save it
            try {
              await _firestore.collection('users').doc(newUser.id).set(newUser.toMap());
            } catch (e) {
              print('Error saving user model: $e');
            }
            return newUser;
          }
        }
      }
      print('User credential is null after Firebase sign-in');
      return null;
    } catch (e) {
      print('Error signing in with Google: $e');
      print('Error type: ${e.runtimeType}');
      if (e.toString().contains('PlatformException')) {
        print('PlatformException details: $e');
      }
      rethrow;
    }
  }

  // Register with email and password
  Future<UserModel?> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
    UserRole role = UserRole.madrassa,
    String? mosqueId,
    String? mosqueName,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        // Create user document in Firestore
        final newUser = UserModel(
          id: userCredential.user!.uid,
          email: email,
          displayName: displayName,
          role: role,
          mosqueId: mosqueId,
          mosqueName: mosqueName,
          createdAt: DateTime.now(),
          lastLoginAt: DateTime.now(),
        );

        await _firestore.collection('users').doc(newUser.id).set(newUser.toMap());

        // Update display name in Firebase Auth
        await userCredential.user!.updateDisplayName(displayName);

        return newUser;
      }
      return null;
    } catch (e) {
      print('Error registering: $e');
      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      if (_googleSignInInstance != null) {
        try {
          await _googleSignInInstance!.signOut();
        } catch (e) {
          print('Google sign-out failed (ignored): $e');
        }
      }
      await _auth.signOut();
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      print('Error resetting password: $e');
      rethrow;
    }
  }

  // Update user role (Admin only)
  Future<void> updateUserRole(String userId, UserRole newRole) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'role': newRole.value,
      });
    } catch (e) {
      print('Error updating user role: $e');
      rethrow;
    }
  }

  // Update user info
  Future<void> updateUserInfo(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.id).update(user.toMap());
    } catch (e) {
      print('Error updating user info: $e');
      rethrow;
    }
  }

  // Get all users (Admin/Madrassa only)
  Future<List<UserModel>> getAllUsers({UserRole? roleFilter}) async {
    try {
      Query query = _firestore.collection('users');

      if (roleFilter != null) {
        query = query.where('role', isEqualTo: roleFilter.value);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting users: $e');
      return [];
    }
  }

  // Delete user (Admin only)
  Future<void> deleteUser(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isActive': false,
      });
    } catch (e) {
      print('Error deleting user: $e');
      rethrow;
    }
  }
}
