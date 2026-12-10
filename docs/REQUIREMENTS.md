# Mini-projet Flutter — Requirements & decisions

## Subject
**Food ordering app** — browse meals (REST API: TheMealDB, free, no key), cart → order → push notification → (bonus) Stripe test payment.

## Team
3–4 students. Each student must build and be able to explain their own modules.

## Mandatory requirements (from the teacher's mail)
All done and checked on the phone (M0–M5). Where each one is in the code and in the demo: [`TRACEABILITY.md`](TRACEABILITY.md).

- [x] Firebase: Cloud Firestore database
- [x] FirebaseAuth: email/password **and** Google Sign-In
- [x] Forms with validation (`Form`, `TextFormField`, validators) — login, sign-up and every input form, with clear error messages
- [x] Push notifications (`firebase_messaging`):
  - received in foreground and background
  - tapping a notification opens the related screen
  - at least one notification triggered by an in-app action (e.g. order confirmation)
- [x] Multilingual: French, English, Arabic (`flutter_localizations`, `intl`), language switch in-app, correct RTL in Arabic
- [x] Light/dark theme toggle, choice persisted across restarts
- [x] Menus: `Drawer`, `BottomNavigationBar`, `TabBar`
- [x] At least **10 distinct screens** (dialogs and bottom sheets do not count)
- [x] Animations: `Hero`, `AnimatedContainer`, `AnimatedOpacity`, Lottie…
- [x] State management: Provider / Riverpod / Bloc
- [x] Advanced navigation: named routes, arguments between screens, nested navigation
- [x] REST API: `http` or `dio`, `FutureBuilder`, `ListView.builder`
- [x] Error & loading handling: `SnackBar`, `CircularProgressIndicator`, empty and error states
- [x] Ads: `google_mobile_ads`, at least one banner + one interstitial — **Google test IDs only**

## Bonus (optional)
- [x] Online payment, full flow (cart → payment → confirmation) in test/sandbox mode (Stripe test, Konnect sandbox…), each transaction saved in Firestore — Stripe test mode through the worker, `payments` collection (B3, `lib/bonus/payment/README.md`)
- [x] AI / Machine Learning feature — Gemini meal suggestions (the app calls Gemini with the Firestore menu), keyword fallback (B2, `lib/bonus/ai/README.md`)
- [x] Local database (sqflite, Hive) for offline use — cart + 7-day recipe cache in sqflite, offline strip (B1, `lib/bonus/offline/README.md`)

## Constraints & decisions so far
- Flutter **3.16.2 / Dart 3.2.2** is kept (no upgrade) → packages must be pinned to versions compatible with Dart 3.2.
- Follow the course conventions (from the teacher's TP corrections, github.com/ouzss2):
  - State management: **Provider** (`ChangeNotifier` with `isLoading` / `errorMessage` fields)
  - REST: **`http`** package
  - Firebase: `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`
  - Lottie splash screens, `shared_preferences` for small persisted settings, `sqflite` for local DB
