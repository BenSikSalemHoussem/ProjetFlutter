// Firebase options for the Android app (written by hand from
// android/app/google-services.json, because the FlutterFire CLI needs a newer Dart).
//
// These values are NOT secrets: they identify the Firebase project and are
// shipped in every APK. Access is protected by Firestore security rules.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static const FirebaseOptions currentPlatform = android;

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDXol2KaYB90onvAqbCHoFCHXk5jyfqXRk',
    appId: '1:1001884217986:android:83c8021995bbda38c8ba9b',
    messagingSenderId: '1001884217986',
    projectId: 'foodorder-miniprojet',
    storageBucket: 'foodorder-miniprojet.firebasestorage.app',
  );
}
