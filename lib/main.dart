// M0 dependency spike.
//
// This temporary app only proves that every package planned for the project
// compiles into a release APK on Flutter 3.16.2 / Dart 3.2.2. It is replaced by
// the real app entry point in milestone M1.
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'firebase_options.dart';

/// One type from each package, so the compiler really links every package.
const List<Type> spikeTypes = <Type>[
  CachedNetworkImage,
  FirebaseFirestore,
  FirebaseFunctions,
  Connectivity,
  FirebaseAuth,
  Firebase,
  FirebaseMessaging,
  FlutterLocalNotificationsPlugin,
  GlobalMaterialLocalizations,
  Stripe,
  MobileAds,
  GoogleSignIn,
  http.Client,
  NumberFormat,
  Lottie,
  ChangeNotifierProvider,
  SharedPreferences,
  Database,
];

/// Runs in a separate isolate when a push arrives while the app is in the
/// background or killed. Android shows the notification by itself; this only logs.
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('FCM background message: ${message.messageId} ${message.data}');
}

/// Android channel used by order notifications (same id as the manifest default).
const AndroidNotificationChannel ordersChannel = AndroidNotificationChannel(
  'orders_channel',
  'Orders',
  description: 'Order status updates',
  importance: Importance.high,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);
  await FlutterLocalNotificationsPlugin()
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(ordersChannel);
  runApp(const SpikeApp());
}

class SpikeApp extends StatelessWidget {
  const SpikeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Foodorder M0 spike',
      theme: ThemeData(colorSchemeSeed: Colors.deepOrange, useMaterial3: true),
      home: const SpikeScreen(),
    );
  }
}

class SpikeScreen extends StatefulWidget {
  const SpikeScreen({super.key});

  @override
  State<SpikeScreen> createState() => _SpikeScreenState();
}

class _SpikeScreenState extends State<SpikeScreen> {
  String _googleResult = 'Not signed in';
  bool _busy = false;
  String _fcmToken = 'Getting FCM token...';
  String _lastPush = 'No push opened yet';

  @override
  void initState() {
    super.initState();
    _setUpMessaging();
  }

  /// M0 check: the device gets an FCM token, and tapping a push opens the app
  /// with the message data (route, orderId).
  Future<void> _setUpMessaging() async {
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission();
    final token = await messaging.getToken();
    debugPrint('FCM_TOKEN=$token');
    if (!mounted) return;
    setState(() => _fcmToken = '${settings.authorizationStatus.name}\n$token');

    final initial = await messaging.getInitialMessage();
    if (initial != null) _showOpened('cold start', initial);
    FirebaseMessaging.onMessageOpenedApp.listen((m) => _showOpened('background', m));
    FirebaseMessaging.onMessage.listen((m) => _showOpened('foreground', m));
  }

  void _showOpened(String how, RemoteMessage m) {
    debugPrint('FCM $how: ${m.notification?.title} ${m.data}');
    if (!mounted) return;
    setState(() => _lastPush = '$how: ${m.notification?.body} data=${m.data}');
  }

  /// M0 check: Google Sign-In returns a Firebase user on the phone.
  Future<void> _signInWithGoogle() async {
    setState(() => _busy = true);
    try {
      final account = await GoogleSignIn().signIn();
      if (account == null) {
        setState(() => _googleResult = 'Cancelled');
        return;
      }
      final auth = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: auth.idToken,
        accessToken: auth.accessToken,
      );
      final result = await FirebaseAuth.instance.signInWithCredential(credential);
      setState(() => _googleResult = 'Signed in: ${result.user?.email} (uid ${result.user?.uid})');
    } catch (e) {
      setState(() => _googleResult = 'Error: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    await GoogleSignIn().signOut();
    await FirebaseAuth.instance.signOut();
    setState(() => _googleResult = 'Not signed in');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('M0 dependency spike')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Firebase project: ${Firebase.app().options.projectId}'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _signInWithGoogle,
            icon: const Icon(Icons.login),
            label: const Text('Sign in with Google'),
          ),
          TextButton(onPressed: _busy ? null : _signOut, child: const Text('Sign out')),
          if (_busy) const LinearProgressIndicator(),
          SelectableText(_googleResult, key: const Key('googleResult')),
          const Divider(height: 32),
          const Text('FCM token:'),
          SelectableText(_fcmToken, key: const Key('fcmToken')),
          const SizedBox(height: 8),
          Text(_lastPush, key: const Key('lastPush')),
          const Divider(height: 32),
          for (var i = 0; i < spikeTypes.length; i++)
            ListTile(
              dense: true,
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: Text(spikeTypes[i].toString()),
              subtitle: Text(p.basename('package_$i')),
            ),
        ],
      ),
    );
  }
}
