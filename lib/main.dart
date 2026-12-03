import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/services/auth_service.dart';
import 'features/notifications/services/push_service.dart';
import 'features/settings/providers/settings_provider.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Background push handler + Android notification channel.
  await PushService.init();

  // Language and theme are read BEFORE the first frame: no flash.
  final settings = await SettingsProvider.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider(AuthService(), settings, PushService())),
        // M2-M3 add MenuProvider, CartProvider, OrdersProvider, AdminProvider here.
      ],
      child: const FoodorderApp(),
    ),
  );
}
