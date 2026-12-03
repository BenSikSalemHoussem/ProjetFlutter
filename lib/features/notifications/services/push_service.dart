import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/config/app_config.dart';
import '../../../firebase_options.dart';

/// Runs in its own isolate when a push arrives while the app is in the
/// background or closed. Android shows the notification itself.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('FCM background message: ${message.messageId} ${message.data}');
}

/// Push notifications, M1 part: channel, background handler and the device
/// token saved under the user (CUJ 1). Tap routing and foreground display
/// are added in M4.
class PushService {
  PushService({FirebaseMessaging? messaging, FirebaseFirestore? db})
      : _messaging = messaging ?? FirebaseMessaging.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;
  StreamSubscription<String>? _refreshSub;

  static const AndroidNotificationChannel ordersChannel = AndroidNotificationChannel(
    AppConfig.notificationChannelId,
    'Orders',
    description: 'Order status updates',
    importance: Importance.high,
  );

  /// Call once in main(), before runApp.
  static Future<void> init() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(ordersChannel);
  }

  DocumentReference<Map<String, dynamic>> _tokenDoc(String uid, String token) =>
      _db.collection('users').doc(uid).collection('fcmTokens').doc(token);

  /// Asks for notification permission (Android 13+), then saves this device's
  /// token under users/{uid}/fcmTokens/{token} so the worker can push to it.
  Future<void> registerToken(String uid) async {
    try {
      await _messaging.requestPermission();
      final token = await _messaging.getToken();
      if (token == null) return;
      debugPrint('FCM_TOKEN=$token');
      await _saveToken(uid, token);
      await _refreshSub?.cancel();
      _refreshSub = _messaging.onTokenRefresh.listen((t) => _saveToken(uid, t));
    } catch (e) {
      // A missing token must never block sign-in.
      debugPrint('registerToken failed: $e');
    }
  }

  Future<void> _saveToken(String uid, String token) => _tokenDoc(uid, token).set({
        'platform': defaultTargetPlatform.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// Called on sign-out, while still signed in, so the next user of this
  /// phone does not receive the previous user's pushes.
  Future<void> removeToken(String uid) async {
    await _refreshSub?.cancel();
    _refreshSub = null;
    try {
      final token = await _messaging.getToken();
      if (token != null) await _tokenDoc(uid, token).delete();
    } catch (e) {
      debugPrint('removeToken failed: $e');
    }
  }
}
