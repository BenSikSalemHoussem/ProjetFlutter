import 'package:flutter/foundation.dart';

import '../../app/route_args.dart';
import '../../app/routes.dart';

/// The ONLY place that opens a screen from a notification tap.
///
/// The three tap paths (app closed: getInitialMessage / launch details;
/// app in background: onMessageOpenedApp; app in foreground: local
/// notification callback) all call [handle]. The target is kept as
/// "pending" until the home shell is on screen for the SAME user the push
/// was sent to; then it is pushed on the root navigator, over any tab.
///
/// Why wait for the shell: on a cold start the splash screen replaces
/// itself with /home; pushing earlier would be replaced too.
class NotificationRouter {
  NotificationRouter._();
  static final NotificationRouter instance = NotificationRouter._();

  Map<String, String>? _pending;
  Object? _shell;
  String? _shellUid;

  /// Push data: {type: "order_status", orderId, status, uid} (all strings).
  void handle(Map<String, dynamic> data) {
    final orderId = data['orderId']?.toString() ?? '';
    if (data['type'] != 'order_status' || orderId.isEmpty) return;
    _pending = {'orderId': orderId, 'uid': data['uid']?.toString() ?? ''};
    flush();
  }

  /// Called by HomeShell once it is on screen, and again when its user
  /// changes (uid is null while the profile loads after a sign-in).
  void attachShell(Object shell, String? uid) {
    _shell = shell;
    _shellUid = uid;
    flush();
  }

  /// Called when that shell goes away (logout). A newer shell that attached
  /// in the meantime is kept.
  void detachShell(Object shell) {
    if (!identical(shell, _shell)) return;
    _shell = null;
    _shellUid = null;
  }

  void flush() {
    final pending = _pending;
    final uid = _shellUid;
    final navigator = rootNavigatorKey.currentState;
    if (pending == null || uid == null || navigator == null) return;
    _pending = null;
    // A push for another account (the phone changed user since): drop it,
    // the rules would refuse to show that order anyway.
    if (pending['uid']!.isNotEmpty && pending['uid'] != uid) {
      debugPrint('notification for another user dropped');
      return;
    }
    navigator.pushNamed(Routes.orderTracking, arguments: OrderArgs(pending['orderId']!));
  }
}
