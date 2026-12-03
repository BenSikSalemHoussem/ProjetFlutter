import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Is the phone connected to a network? Used to disable actions that need
/// the server (checkout, admin edits) with an explanation.
/// A failed call (SocketException, "unavailable") stays the real signal:
/// being on Wi-Fi does not guarantee internet.
class ConnectivityService extends ChangeNotifier {
  ConnectivityService({Connectivity? connectivity}) : _connectivity = connectivity ?? Connectivity() {
    _sub = _connectivity.onConnectivityChanged.listen(_update);
    _connectivity.checkConnectivity().then(_update).catchError((Object _) {});
  }

  final Connectivity _connectivity;
  late final StreamSubscription<List<ConnectivityResult>> _sub;
  bool _isOffline = false;

  bool get isOffline => _isOffline;

  void _update(List<ConnectivityResult> results) {
    final offline = results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    if (offline == _isOffline) return;
    _isOffline = offline;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
