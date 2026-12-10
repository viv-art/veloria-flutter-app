import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../config/api_config.dart';

// The two kinds of account in Veloria.
enum UserRole { buyer, seller }

extension UserRoleText on UserRole {
  String get label => this == UserRole.buyer ? 'Buyer' : 'Seller';

  UserRole get other =>
      this == UserRole.buyer ? UserRole.seller : UserRole.buyer;
}

class AuthService {
  AuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  /// Creates a Firebase account and saves its role in Firestore
  /// and PostgreSQL.
  ///
  /// Returns null on success, or an error message on failure.
  static Future<String?> signUp({
    required String email,
    required String password,
    required UserRole role,
    String? fullName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        await _auth.signOut();
        return 'Account creation failed. Please try again.';
      }

      // Save the user's profile and account type in Firestore.
      final profileData = <String, dynamic>{
        'email': user.email,
        'role': role.name,
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (fullName != null && fullName.trim().isNotEmpty) {
        profileData['fullName'] = fullName.trim();

        // Also save the name to Firebase Authentication.
        await user.updateDisplayName(fullName.trim());
      }

      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(profileData);

      // Save the user's profile in PostgreSQL.
      final backendError = await saveProfileToBackend(role: role);

      if (backendError != null) {
        await _auth.signOut();
        return 'Could not synchronise your account: $backendError';
      }

      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'This email already has an account. Please log in.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'weak-password':
          return 'Your password is too weak. Please choose a stronger one.';
        case 'operation-not-allowed':
          return 'Email registration is not enabled in Firebase.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        default:
          return e.message ??
              'Could not create your account. Please try again.';
      }
    } on FirebaseException catch (e) {
      try {
        await _auth.currentUser?.delete();
      } catch (_) {
        // Cleanup may fail if Firebase requires fresh authentication.
      }

      await _auth.signOut();

      return 'We could not save your account profile. '
          'Please check your connection and try again. (${e.code})';
    } catch (_) {
      await _auth.signOut();
      return 'Something went wrong. Please try again.';
    }
  }

  /// Signs in a user and checks their account type.
  ///
  /// Also synchronises their profile with PostgreSQL.
  /// Returns null on success, or an error message on failure.
  static Future<String?> logIn({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        await _auth.signOut();
        return 'Login failed. Please try again.';
      }

      // Retrieve the account profile from Firestore.
      final profile = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      if (!profile.exists) {
        await _auth.signOut();
        return 'Your account profile was not found. Please contact support.';
      }

      final savedRole = profile.data()?['role'];

      // Verify the user's account type.
      if (savedRole != role.name) {
        await _auth.signOut();

        return savedRole == 'buyer'
            ? 'This is a buyer account. Please log in as a buyer.'
            : savedRole == 'seller'
            ? 'This is a seller account. Please log in as a seller.'
            : 'Your account type could not be verified.';
      }

      // Save or synchronise the user's profile in PostgreSQL.
      final backendError = await saveProfileToBackend(role: role);

      if (backendError != null) {
        await _auth.signOut();
        return 'Could not synchronise your account: $backendError';
      }

      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-not-found':
        case 'invalid-credential':
          return 'Incorrect email or password.';
        case 'wrong-password':
          return 'Incorrect password. Please try again.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        default:
          return e.message ?? 'Could not log in. Please try again.';
      }
    } on FirebaseException catch (e) {
      await _auth.signOut();

      return 'We could not verify your account. '
          'Please check your connection and try again. (${e.code})';
    } catch (_) {
      await _auth.signOut();
      return 'Something went wrong. Please try again.';
    }
  }

  /// Changes the current user's email address.
  ///
  /// Returns null on success, or an error message on failure.
  static Future<String?> changeEmail({
    required String currentPassword,
    required String newEmail,
  }) async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        return 'Please log in before changing your email.';
      }

      final email = newEmail.trim();

      if (email.isEmpty) {
        return 'Please enter your new email address.';
      }

      if (user.email?.toLowerCase() == email.toLowerCase()) {
        return 'Your new email is the same as your current email.';
      }

      // Reauthenticate the user before changing sensitive account details.
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);

      // Update the email in Firebase Authentication.
      await user.verifyBeforeUpdateEmail(email);

      // Synchronise the pending email in Firestore.
      await _firestore.collection('users').doc(user.uid).update({
        'pendingEmail': email,
      });

      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'email-already-in-use':
          return 'This email is already associated with another account.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Your current password is incorrect.';
        case 'requires-recent-login':
          return 'Please log in again before changing your email.';
        case 'user-not-found':
          return 'Your account could not be found. Please log in again.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'operation-not-allowed':
          return 'This email update method is not enabled.';
        default:
          return e.message ??
              'Could not change your email. Please try again.';
      }
    } on FirebaseException catch (e) {
      return 'Your email update could not be completed in your profile. '
          'Please try again. (${e.code})';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Checks whether the new email has been verified and synchronises
  /// the confirmed email with the user's Firestore profile.
  static Future<String?> syncVerifiedEmail() async {
    try {
      var user = _auth.currentUser;

      if (user == null) {
        return 'Please log in again to verify your email update.';
      }

      await user.reload();

      user = _auth.currentUser;

      if (user == null) {
        return 'Your account could not be refreshed. Please log in again.';
      }

      final profileRef = _firestore.collection('users').doc(user.uid);
      final profile = await profileRef.get();

      if (!profile.exists) {
        return 'Your account profile could not be found.';
      }

      final pendingEmail = profile.data()?['pendingEmail'] as String?;

      if (pendingEmail == null || pendingEmail.isEmpty) {
        return 'There is no pending email change to verify.';
      }

      if (user.email?.toLowerCase() != pendingEmail.toLowerCase()) {
        return 'The new email has not been confirmed yet. '
            'Please open the verification email and follow its instructions.';
      }

      await profileRef.update({
        'email': user.email,
        'pendingEmail': FieldValue.delete(),
      });

      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Could not verify your email update.';
    } on FirebaseException catch (e) {
      return 'Could not synchronise your account profile. (${e.code})';
    } catch (_) {
      return 'Something went wrong while checking your email.';
    }
  }

  /// Changes the current user's password.
  ///
  /// Requires the current password for reauthentication.
  /// Returns null on success, or an error message on failure.
  static Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        return 'Please log in before changing your password.';
      }

      final currentEmail = user.email;

      if (currentEmail == null || currentEmail.isEmpty) {
        return 'Your account does not have an email address.';
      }

      if (currentPassword.isEmpty) {
        return 'Please enter your current password.';
      }

      if (newPassword.length < 8) {
        return 'Your new password must contain at least 8 characters.';
      }

      if (currentPassword == newPassword) {
        return 'Your new password must be different from your current password.';
      }

      // Verify the user's identity before changing their password.
      final credential = EmailAuthProvider.credential(
        email: currentEmail,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);

      // Update the actual Firebase Authentication password.
      await user.updatePassword(newPassword);

      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return 'Your current password is incorrect.';
        case 'weak-password':
          return 'Your new password is too weak. Please choose a stronger one.';
        case 'requires-recent-login':
          return 'Please log in again before changing your password.';
        case 'user-not-found':
          return 'Your account could not be found. Please log in again.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'operation-not-allowed':
          return 'Password changes are not enabled for this account.';
        default:
          return e.message ??
              'Could not change your password. Please try again.';
      }
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }


  static Future<String?> resetPassword({
    required String email,
  }) async {
    try {
      final userEmail = email.trim();

      if (userEmail.isEmpty) {
        return 'Please enter your email address.';
      }

      await _auth.sendPasswordResetEmail(
        email: userEmail,
      );

      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-not-found':
          return 'No account was found with this email address.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        default:
          return e.message ??
              'Could not send the password reset email. Please try again.';
      }
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Saves the authenticated user's profile in our Node.js backend.
  static Future<String?> saveProfileToBackend({
    required UserRole role,
  }) async {
    try {
      final user = _auth.currentUser;

      if (user == null) {
        print('PROFILE ERROR: No authenticated user found.');
        return 'Please log in first.';
      }

      print('PROFILE: Getting Firebase ID token...');

      final idToken = await user.getIdToken();

      if (idToken == null) {
        print('PROFILE ERROR: Firebase ID token is null.');
        return 'Could not retrieve your authentication token.';
      }

      print('PROFILE: Sending request to Node.js backend...');

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({
          'account_type': role.name,
        }),
      );

      print('PROFILE: HTTP status: ${response.statusCode}');
      print('PROFILE: Response body: ${response.body}');

      final result = jsonDecode(response.body);

      if (response.statusCode == 201) {
        print('PROFILE: Successfully saved to backend.');
        return null;
      }

      return result['message'] ?? 'Could not save your profile.';
    } catch (e) {
      print('PROFILE EXCEPTION: $e');
      return 'Backend connection failed: $e';
    }
  }

  /// Signs out the currently authenticated user.
  static Future<void> signOut() async {
    await _auth.signOut();
  }
}