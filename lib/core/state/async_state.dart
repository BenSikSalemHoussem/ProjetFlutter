import 'package:flutter/foundation.dart';

import '../l10n/messages.dart';
import '../utils/firebase_error_messages.dart';

/// The course "isLoading / errorMessage" pattern, written once.
/// A provider mixes this in and wraps each action in [runGuarded].
mixin AsyncState on ChangeNotifier {
  bool _isLoading = false;
  Msg? _error;

  bool get isLoading => _isLoading;

  /// Message of the last failed action, or null.
  Msg? get error => _error;

  /// Runs [action] with loading on; on failure stores the message and returns null.
  Future<T?> runGuarded<T>(Future<T> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      return await action();
    } catch (e, stack) {
      debugPrint('runGuarded error: $e\n$stack');
      _error = messageForError(e);
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }
}
