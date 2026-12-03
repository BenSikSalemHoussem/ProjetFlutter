# Mini-projet Flutter — Requirements & decisions

## Subject
**Food ordering app** — browse meals (REST API: TheMealDB, free, no key), cart → order → push notification → (bonus) Stripe test payment.

## Team
3–4 students. Each student must build and be able to explain their own modules.

## Mandatory requirements (from the teacher's mail)
- [ ] Firebase: Cloud Firestore database
- [ ] FirebaseAuth: email/password **and** Google Sign-In
- [ ] Forms with validation (`Form`, `TextFormField`, validators) — login, sign-up and every input form, with clear error messages
- [ ] Push notifications (`firebase_messaging`):
  - received in foreground and background
  - tapping a notification opens the related screen
  - at least one notification triggered by an in-app action (e.g. order confirmation)
- [ ] Multilingual: French, English, Arabic (`flutter_localizations`, `intl`), language switch in-app, correct RTL in Arabic
- [ ] Light/dark theme toggle, choice persisted across restarts
- [ ] Menus: `Drawer`, `BottomNavigationBar`, `TabBar`
- [ ] At least **10 distinct screens** (dialogs and bottom sheets do not count)
- [ ] Animations: `Hero`, `AnimatedContainer`, `AnimatedOpacity`, Lottie…
- [ ] State management: Provider / Riverpod / Bloc
- [ ] Advanced navigation: named routes, arguments between screens, nested navigation
- [ ] REST API: `http` or `dio`, `FutureBuilder`, `ListView.builder`
- [ ] Error & loading handling: `SnackBar`, `CircularProgressIndicator`, empty and error states
- [ ] Ads: `google_mobile_ads`, at least one banner + one interstitial — **Google test IDs only**

## Bonus (optional)
- [ ] Online payment, full flow (cart → payment → confirmation) in test/sandbox mode (Stripe test, Konnect sandbox…), each transaction saved in Firestore
- [ ] AI / Machine Learning feature
- [ ] Local database (sqflite, Hive) for offline use

## Constraints & decisions so far
- Flutter **3.16.2 / Dart 3.2.2** is kept (no upgrade) → packages must be pinned to versions compatible with Dart 3.2.
- Follow the course conventions (from the teacher's TP corrections, github.com/ouzss2):
  - State management: **Provider** (`ChangeNotifier` with `isLoading` / `errorMessage` fields)
  - REST: **`http`** package
  - Firebase: `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`
  - Lottie splash screens, `shared_preferences` for small persisted settings, `sqflite` for local DB
