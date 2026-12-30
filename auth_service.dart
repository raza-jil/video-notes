import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/error_helper.dart';

/// All Firebase Authentication code lives here (UI never calls Firebase Auth).
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  static const _timeout = Duration(seconds: 15);

  User? get currentUser => _auth.currentUser;

  /// Emits whenever the user logs in/out OR their profile (name) changes.
  Stream<User?> get userChanges => _auth.userChanges();

  // ---------- SIGN UP ----------
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth
        .createUserWithEmailAndPassword(
            email: email.trim(), password: password)
        .timeout(_timeout);
    // Save the full name inside the Firebase user profile
    try {
      await cred.user?.updateDisplayName(name.trim()).timeout(_timeout);
      await cred.user?.sendEmailVerification().timeout(_timeout);
      await cred.user?.reload().timeout(_timeout);
      // Do not keep an unverified account signed in.
      await _auth.signOut();
    } catch (_) {
      // If verification could not be sent, sign out so the user cannot enter
      // the application without completing the verification process.
      await _auth.signOut();
      rethrow;
    }
  }

  // ---------- LOGIN ----------
  Future<void> signIn({required String email, required String password}) async {
    final credential = await _auth
        .signInWithEmailAndPassword(email: email.trim(), password: password)
        .timeout(_timeout);
    await credential.user?.reload().timeout(_timeout);
    if (credential.user?.emailVerified != true) {
      await _auth.signOut();
      throw EmailNotVerifiedException();
    }
  }

  // ---------- FORGOT PASSWORD ----------
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim()).timeout(_timeout);
  }

  // ---------- LOGOUT ----------
  Future<void> signOut() => _auth.signOut();
}
