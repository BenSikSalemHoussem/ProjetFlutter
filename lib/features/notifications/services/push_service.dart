import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../firebase_options.dart';
import '../notification_router.dart';

/// Runs in its own isolate when a push arrives while the app is in the
/// background or closed. Android shows the notification itself (it has a
/// "notification" block); the tap comes back through onMessageOpenedApp or
/// getInitialMessage.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('FCM background message: ${message.messageId} ${message.data}');
}

/// Push notifications: Android channel, device token saved under the user,
/// foreground display, and the three tap paths (all sent to NotificationRouter).
class PushService {
  PushService({FirebaseMessaging? messaging, FirebaseFirestore? db})
      : _messaging = messaging ?? FirebaseMessaging.instance,
        _db = db ?? FirebaseFirestore.instance;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;
  StreamSubscription<String>? _refreshSub;

  static final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel ordersChannel = AndroidNotificationChannel(
    AppConfig.notificationChannelId,
    'Orders',
    description: 'Order status updates',
    importance: Importance.high,
  );

  /// Call once in main(), before runApp.
  static Future<void> init() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await _local.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('ic_stat_notification')),
      // Tap on a notification shown by the app itself (foreground path).
      onDidReceiveNotificationResponse: (response) => _routePayload(response.payload),
    );
    await _local
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(ordersChannel);

    // 1) App in the foreground: FCM does not display anything, we do.
    FirebaseMessaging.onMessage.listen((message) {
      final n = message.notification;
      if (n == null) return;
      unawaited(_show(message.data, n.title ?? '', n.body ?? ''));
    });
    // 2) App in the background, user taps the system notification.
    FirebaseMessaging.onMessageOpenedApp.listen((m) => NotificationRouter.instance.handle(m.data));
    // 3) App was closed: the tap that launched it.
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) NotificationRouter.instance.handle(initial.data);
    // ... or a tap on one of our local notifications that launched the app.
    final launch = await _local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) _routePayload(launch!.notificationResponse?.payload);
  }

  /// Payload of local notifications = the same data map as the FCM push, as JSON.
  static void _routePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    try {
      NotificationRouter.instance.handle(Map<String, dynamic>.from(jsonDecode(payload) as Map));
    } catch (e) {
      debugPrint('bad notification payload: $e');
    }
  }

  /// One tray entry per order: Android identifies a notification by
  /// (tag, id), and the worker's pushes use tag = orderId with id 0. Using
  /// the same pair here, a newer status (local or pushed) replaces the
  /// older one, and onlyAlertOnce avoids a second sound.
  static Future<void> _show(Map<String, dynamic> data, String title, String body) {
    final orderId = data['orderId']?.toString() ?? '';
    return _local.show(
      0,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          ordersChannel.id,
          ordersChannel.name,
          channelDescription: ordersChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          onlyAlertOnce: true,
          tag: orderId,
          color: AppTheme.seed,
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
      payload: jsonEncode(data),
    );
  }

  /// Shown by the app right after checkout, so the customer sees "order
  /// received" even if the push is late or the worker cannot reach FCM.
  Future<void> showLocalOrderReceived({
    required String orderId,
    required String uid,
    required String title,
    required String body,
  }) =>
      _show({'type': 'order_status', 'orderId': orderId, 'status': 'received', 'uid': uid}, title, body);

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

  /// Called on sign-out, while still signed in: delete the token document,
  /// then the token itself, so the next user of this phone gets a fresh one
  /// and never receives the previous user's pushes.
  Future<void> removeToken(String uid) async {
    await _refreshSub?.cancel();
    _refreshSub = null;
    try {
      final token = await _messaging.getToken();
      if (token != null) await _tokenDoc(uid, token).delete();
      await _messaging.deleteToken();
    } catch (e) {
      debugPrint('removeToken failed: $e');
    }
  }
}
