import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class EmailNotVerifiedException implements Exception {}

class DuplicateException implements Exception {
  final String message;
  DuplicateException(this.message);
}

/// Converts Firebase and network errors into accurate, user-friendly messages.
String friendlyError(Object e) {
  if (e is DuplicateException) return e.message;
  if (e is EmailNotVerifiedException) {
    return 'Please verify your email address using the link sent to your inbox before logging in.';
  }
  if (e is TimeoutException) {
    return 'The request timed out. Your internet may be working, but the app did not receive a response from the server in time. Check your connection and try again.';
  }
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'This email is already registered. Try logging in.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in Firebase Authentication.';
      case 'network-request-failed':
        return 'The app cannot reach Firebase Authentication. Your device may still be connected to the internet. Possible causes include a network blocking Google/Firebase services, DNS or VPN problems, firewall restrictions, or an incorrect Firebase configuration. Check these and try again.';
      default:
        return 'Firebase Authentication error (${e.code}): ${e.message ?? 'Please try again.'}';
    }
  }
  if (e is FirebaseException) {
    switch (e.code) {
      case 'permission-denied':
        return 'Firebase denied access to this data. Check your Firestore security rules and signed-in user permissions.';
      case 'unavailable':
        return 'Firebase Firestore is temporarily unreachable. This does not always mean your device has no internet. Check your Firebase project status, network restrictions, and try again.';
      case 'not-found':
        return 'This record or Firebase resource was not found.';
      case 'unauthenticated':
        return 'Your session is not authenticated. Please log in again.';
      case 'deadline-exceeded':
        return 'Firebase did not respond before the request deadline. The connection may be slow or the service may be temporarily unavailable.';
      default:
        return 'Firebase error (${e.code}): ${e.message ?? 'Please try again.'}';
    }
  }
  return 'Unexpected error: $e';
}

/// Displays errors in a popup dialog.
Future<void> showFriendlyErrorDialog(
  BuildContext context,
  Object error,
) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Something went wrong'),
      content: SingleChildScrollView(child: Text(friendlyError(error))),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
