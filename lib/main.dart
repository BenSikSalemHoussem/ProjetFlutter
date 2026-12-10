import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'core/network/connectivity_service.dart';
import 'features/admin/providers/admin_provider.dart';
import 'features/ads/services/ads_service.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/services/auth_service.dart';
import 'features/cart/providers/cart_provider.dart';
import 'features/cart/services/cart_repository.dart';
import 'features/menu/providers/menu_provider.dart';
import 'features/menu/services/meals_service.dart';
import 'features/notifications/services/push_service.dart';
import 'features/orders/providers/orders_provider.dart';
import 'features/orders/services/orders_service.dart';
import 'features/settings/providers/settings_provider.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Background push handler + Android notification channel.
  await PushService.init();

  // AdMob (test IDs). Not awaited: ads never delay the first frame.
  unawaited(AdsService.instance.init());

  // Language and theme are read BEFORE the first frame: no flash.
  final settings = await SettingsProvider.load();
  final push = PushService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<ConnectivityService>(create: (_) => ConnectivityService()),
        Provider<PushService>.value(value: push),
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider(AuthService(), settings, push)),
        // The menu follows the signed-in user: subscribes on sign-in, clears on logout.
        ChangeNotifierProxyProvider<AuthProvider, MenuProvider>(
          create: (_) => MenuProvider(MealsService()),
          update: (_, auth, menu) => menu!..setUser(auth.user?.uid),
        ),
        // Cart (sqflite) and orders follow the user the same way.
        ChangeNotifierProxyProvider<AuthProvider, CartProvider>(
          create: (_) => CartProvider(SqfliteCartRepository()),
          update: (_, auth, cart) => cart!..setUser(auth.user?.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, OrdersProvider>(
          create: (_) => OrdersProvider(OrdersService()),
          update: (_, auth, orders) => orders!..setUser(auth.user?.uid),
        ),
        // Admin data is loaded only for admins.
        ChangeNotifierProxyProvider<AuthProvider, AdminProvider>(
          create: (_) => AdminProvider(),
          update: (_, auth, admin) => admin!..setAdmin(auth.isAdmin),
        ),
      ],
      child: const FoodorderApp(),
    ),
  );
}
