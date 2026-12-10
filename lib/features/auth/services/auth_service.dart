import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/app_user.dart';

/// Firebase Auth + the users/{uid} profile document.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? db, GoogleSignIn? google})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance,
        _google = google ?? GoogleSignIn();

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final GoogleSignIn _google;

  Stream<User?> authStateChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) => _db.collection('users').doc(uid);

  Future<void> signInWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signUpWithEmail({
    required String name,
    required String email,
    required String password,
    required String locale,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    final user = cred.user!;
    await user.updateDisplayName(name.trim());
    await _userDoc(user.uid).set({
      'email': user.email,
      'displayName': name.trim(),
      'locale': locale,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Returns false if the user closed the Google account picker (not an error).
  Future<bool> signInWithGoogle() async {
    final account = await _google.signIn();
    if (account == null) return false;
    final tokens = await account.authentication;
    final credential = GoogleAuthProvider.credential(idToken: tokens.idToken, accessToken: tokens.accessToken);
    await _auth.signInWithCredential(credential);
    return true;
  }

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email.trim());

  /// Loads users/{uid}; creates it on first sign-in (Google, or a sign-up that
  /// was interrupted). Never writes "role".
  Future<AppUser> loadOrCreateProfile(User user, String locale) async {
    final ref = _userDoc(user.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      // Right after an e-mail sign-up this runs BEFORE the name is saved
      // (createUser fires the auth listener at once). With merge, writing
      // displayName: '' here could wipe the name saved by signUpWithEmail,
      // so an empty name is never written.
      final name = user.displayName?.trim() ?? '';
      await ref.set({
        'email': user.email ?? '',
        if (name.isNotEmpty) 'displayName': name,
        'locale': locale,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return AppUser.fromFirestore(await ref.get());
    }
    return AppUser.fromFirestore(snap);
  }

  Future<void> updateProfile(String uid, Map<String, dynamic> fields) =>
      _userDoc(uid).set(fields, SetOptions(merge: true));

  Future<void> signOut() async {
    await _google.signOut();
    await _auth.signOut();
  }
}
