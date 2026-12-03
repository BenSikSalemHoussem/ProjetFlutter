import 'package:firebase_auth/firebase_auth.dart';

import '../l10n/messages.dart';

/// Turns any error into a message the user can read in their language.
/// Unknown errors become [Msg.generic]; the raw error is never shown.
Msg messageForError(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return Msg.invalidCredential;
      case 'email-already-in-use':
        return Msg.emailInUse;
      case 'weak-password':
        return Msg.weakPassword;
      case 'too-many-requests':
        return Msg.tooManyRequests;
      case 'network-request-failed':
        return Msg.network;
      case 'user-disabled':
        return Msg.userDisabled;
    }
  }
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return Msg.permissionDenied;
      case 'unavailable':
        return Msg.unavailable;
      case 'network_error':
        return Msg.network;
    }
  }
  return Msg.generic;
}
