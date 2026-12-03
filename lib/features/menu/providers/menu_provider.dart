import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/l10n/messages.dart';
import '../../../core/utils/firebase_error_messages.dart';
import '../models/meal.dart';
import '../services/meals_service.dart';

/// Menu state: listens to Firestore `meals` while a user is signed in.
///
/// Created with ChangeNotifierProxyProvider: [setUser] is called every time
/// AuthProvider changes. Signing out cancels the stream and clears the data,
/// so the next user never sees a stale menu (and the rules would refuse the
/// read anyway).
class MenuProvider extends ChangeNotifier {
  MenuProvider(this._service);

  final MealsService _service;

  /// Tab order of the menu (fixed, not alphabetical).
  static const categories = ['Beef', 'Chicken', 'Seafood', 'Pasta', 'Dessert'];

  StreamSubscription<List<Meal>>? _sub;
  String? _uid;
  List<Meal> _meals = const [];
  bool _isLoading = false;
  Msg? _error;

  bool get isLoading => _isLoading;
  Msg? get error => _error;
  List<Meal> get meals => _meals;

  /// Meals grouped by category, every category present (possibly empty).
  Map<String, List<Meal>> get mealsByCategory {
    final map = {for (final c in categories) c: <Meal>[]};
    for (final m in _meals) {
      map[m.category]?.add(m);
    }
    return map;
  }

  Meal? mealById(String id) {
    for (final m in _meals) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Called by the proxy provider with the signed-in uid (or null).
  /// The proxy calls this while widgets are building, and notifying
  /// listeners during a build is not allowed: the work runs just after.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    scheduleMicrotask(() {
      if (_uid != uid) return; // changed again in the meantime
      uid == null ? _reset() : _listen();
    });
  }

  /// Re-subscribes after an error (Retry button).
  void retry() {
    if (_uid != null) _listen();
  }

  void _listen() {
    _sub?.cancel();
    _isLoading = _meals.isEmpty;
    _error = null;
    notifyListeners();
    _sub = _service.watchMeals().listen(
      (meals) {
        _meals = meals;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e, StackTrace stack) {
        debugPrint('MenuProvider stream error: $e\n$stack');
        _isLoading = false;
        _error = messageForError(e);
        notifyListeners();
      },
    );
  }

  void _reset() {
    _sub?.cancel();
    _sub = null;
    _meals = const [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
