import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/state/async_state.dart';
import '../../notifications/services/push_service.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';

/// Who is signed in, their profile and role, and the auth actions.
class AuthProvider extends ChangeNotifier with AsyncState {
  AuthProvider(this._service, this._settings, this._push) {
    _sub = _service.authStateChanges().listen(_onAuthChanged);
    _settings.addListener(_onSettingsChanged);
  }

  final AuthService _service;
  final SettingsProvider _settings;
  final PushService _push;
  late final StreamSubscription<User?> _sub;

  AppUser? _user;
  bool _isReady = false;

  AppUser? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;

  /// True once we know whether someone is signed in AND their role is loaded.
  bool get isReady => _isReady;

  Future<void> _onAuthChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      _user = null;
    } else {
      try {
        _user = await _service.loadOrCreateProfile(firebaseUser, _settings.locale.languageCode);
        // Keep the profile language in sync, so pushes come in the user's language.
        if (_user!.locale != _settings.locale.languageCode) await _saveLocale();
        unawaited(_push.registerToken(firebaseUser.uid));
      } catch (e) {
        debugPrint('profile load failed: $e');
        _user = AppUser(uid: firebaseUser.uid, email: firebaseUser.email ?? '', displayName: firebaseUser.displayName ?? '');
      }
    }
    _isReady = true;
    notifyListeners();
  }

  void _onSettingsChanged() {
    if (_user != null && _user!.locale != _settings.locale.languageCode) unawaited(_saveLocale());
  }

  Future<void> _saveLocale() async {
    final code = _settings.locale.languageCode;
    try {
      await _service.updateProfile(_user!.uid, {'locale': code});
      _user = _user!.copyWith(locale: code);
    } catch (e) {
      debugPrint('locale save failed: $e');
    }
  }

  /// Each action returns true on success. On failure [error] holds the message.
  Future<bool> signIn(String email, String password) async {
    await runGuarded(() => _service.signInWithEmail(email, password));
    return error == null;
  }

  Future<bool> signUp(String name, String email, String password) async {
    await runGuarded(() => _service.signUpWithEmail(
          name: name,
          email: email,
          password: password,
          locale: _settings.locale.languageCode,
        ));
    if (error != null) return false;
    // The auth listener may have created the profile before the name was saved.
    final current = _service.currentUser;
    if (current != null) _user = await _service.loadOrCreateProfile(current, _settings.locale.languageCode);
    notifyListeners();
    return true;
  }

  /// Returns null if the user cancelled the Google picker.
  Future<bool?> signInWithGoogle() async {
    final ok = await runGuarded(_service.signInWithGoogle);
    if (error != null) return false;
    return ok == true ? true : null;
  }

  Future<bool> sendPasswordReset(String email) async {
    await runGuarded(() => _service.sendPasswordReset(email));
    return error == null;
  }

  Future<bool> updateProfile({required String displayName, required String phone, required String address}) async {
    final uid = _user?.uid;
    if (uid == null) return false;
    await runGuarded(() => _service.updateProfile(uid, {
          'displayName': displayName.trim(),
          'phone': phone.replaceAll(' ', ''),
          'address': address.trim(),
        }));
    if (error != null) return false;
    _user = _user!.copyWith(displayName: displayName.trim(), phone: phone.replaceAll(' ', ''), address: address.trim());
    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    final uid = _user?.uid;
    if (uid != null) await _push.removeToken(uid); // must run while still signed in
    await _service.signOut();
  }

  @override
  void dispose() {
    _sub.cancel();
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }
}
