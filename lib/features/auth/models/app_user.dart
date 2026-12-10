import 'package:cloud_firestore/cloud_firestore.dart';

/// The users/{uid} document.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName = '',
    this.phone,
    this.address,
    this.locale,
    this.isAdmin = false,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? phone;
  final String? address;
  final String? locale;

  /// True only when role == "admin". The app can never set it (rules); an
  /// admin is made with `cd worker && npm run make-admin -- <email>`.
  final bool isAdmin;

  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return AppUser(
      uid: doc.id,
      email: d['email'] as String? ?? '',
      displayName: d['displayName'] as String? ?? '',
      phone: d['phone'] as String?,
      address: d['address'] as String?,
      locale: d['locale'] as String?,
      isAdmin: d['role'] == 'admin',
    );
  }

  /// Fields the app may write. Never includes "role" (the rules reject it).
  Map<String, dynamic> toFirestore() => {
        'email': email,
        'displayName': displayName,
        if (phone != null) 'phone': phone,
        if (address != null) 'address': address,
        if (locale != null) 'locale': locale,
      };

  AppUser copyWith({String? displayName, String? phone, String? address, String? locale}) => AppUser(
        uid: uid,
        email: email,
        displayName: displayName ?? this.displayName,
        phone: phone ?? this.phone,
        address: address ?? this.address,
        locale: locale ?? this.locale,
        isAdmin: isAdmin,
      );
}
