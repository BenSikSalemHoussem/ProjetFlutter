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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SpikeApp());
}

class SpikeApp extends StatelessWidget {
  const SpikeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Foodorder M0 spike',
      theme: ThemeData(colorSchemeSeed: Colors.deepOrange, useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(title: const Text('M0 dependency spike')),
        body: ListView.builder(
          itemCount: spikeTypes.length,
          itemBuilder: (context, i) => ListTile(
            leading: const Icon(Icons.check_circle, color: Colors.green),
            title: Text(spikeTypes[i].toString()),
            subtitle: Text(p.basename('package_$i')),
          ),
        ),
      ),
    );
  }
}
