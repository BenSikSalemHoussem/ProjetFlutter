# Handoff: where the project is and what comes next

Open this file in a new Claude Code session and say:
"read HANDOFF.md and continue with M5".

Last update: 2026-12-09, after M4 (branch `develop`, commit `41bccf4` + this file).

---

## 1. The project in short

Academic Flutter food-ordering app (team of 4, each student presents a module).

| What | Where |
|---|---|
| Teacher's spec (the checklist to satisfy) | `docs/REQUIREMENTS.md` |
| Full design (milestones M0–M5, bonuses B1–B3, step-by-step file plan) | `docs/designs/food-ordering-app.md` |
| Implementation notes per milestone (deviations from the design) | same file, sections "Implementation notes (M1 … M4)" before "### Milestones and exit criteria" |
| Setup (toolchain, Firebase, worker, secrets) | `docs/SETUP.md` |
| Test accounts and passwords (customer + admin) | `ACCOUNTS.md`, `docs/TEST_ACCOUNTS.md` |
| Module docs | `lib/features/<module>/README.md` (menu, cart, orders, admin, notifications) |
| Review reports from the design phase (EGM) | `*_report.md` at the root, `design_draft.md` |

### Architecture

- **Flutter 3.16.2 / Dart 3.2.2, NOT upgraded.** Package versions are pinned
  exactly in `pubspec.yaml`. APIs newer than 3.16 are forbidden:
  `Color.withValues`, `WidgetState`, `onPopInvokedWithResult` (use
  `PopScope(onPopInvoked:)`). JDK 17.
- **Firebase project `foodorder-miniprojet`, Spark (free) plan**: Auth
  (email + Google), Firestore (eur3), FCM. No Cloud Functions.
- **Laptop worker** (`worker/`, Node 24, firebase-admin, ESM) replaces Cloud
  Functions. Start it with `cd worker && npm start`. It:
  - turns `orderRequests/{id}` (written by the app: meal ids + quantities
    only) into `orders/{id}` with server-side prices (transaction), or
    rejects with an `errorCode`. Requests older than 30 s are refused; the
    app waits 40 s at most.
  - pushes order status changes (FCM) to the customer, in their language
    (`users/{uid}.locale`), using `notifiedStatuses` so a restart never
    pushes twice.
  - holds the secrets: `worker/.env` (Gemini, Stripe test keys) and
    `worker/service-account.json`. **They are committed on purpose (private
    repo).** Do not git-ignore them. If the repo ever becomes public, revoke
    those keys and the demo accounts first.
- **App structure**: `lib/core/` (config, theme, l10n FR/EN/AR with RTL,
  validators, money in millimes, network errors, sqflite `app_database.dart`),
  `lib/features/<module>/{models,services,providers,screens,widgets}`,
  `lib/app/` (routes with typed args, `rootNavigatorKey`).
- **State**: Provider. Uid-dependent providers via
  `ChangeNotifierProxyProvider` (`setUser` deferred with
  `scheduleMicrotask`), reset on logout.
- **Money** is stored as int millimes (1 TND = 1000).
- `cloud_firestore` exports an `Order` type: files using our model import it
  with `hide Order`.
- Firestore rules: `firestore.rules` (deployed). Rules tests:
  `cd worker && npm run test:rules` (uses firebase-tools 13.35.1 because the
  latest CLI needs Java 21).

### Commands

```bash
flutter analyze                      # must say "No issues found!"
flutter test                         # 21 tests
cd worker && npm test                # 18 tests (pricing + push decision)
cd worker && npm run test:rules      # 26 Firestore rules tests (emulator)
cd worker && npm start               # REQUIRED to place orders and get pushes
cd worker && npm run make-admin -- <email> [--create <name> | --revoke]
flutter build apk --release
```

---

## 2. Working rules (from the student)

- **Commit after every step**, on branch `develop`, with **no Claude /
  Co-Authored-By line** in commit messages. Push only when asked.
- Everything in `worker/` must be committed (including `.env` and the
  service-account key); only `worker/node_modules/` is ignored.
- **Run on the real phone after every milestone**:
  `flutter run -d 192.168.11.39:34159` (Samsung SM-S928B, package
  `tn.miniprojet.foodorder`). In `adb devices` it may appear as
  `adb-R5CY23P8YXY-FKo2Hk._adb-tls-connect._tcp`. If it is not reachable,
  ask the student to reconnect it; fall back to the emulator
  (`taraji_pixel`, `emulator-5554`; after a cold boot it may have no network).
  Release APK install: `adb -s <id> install -r build/app/outputs/flutter-apk/app-release.apk`.
- Claude has Chrome access (extension) for consoles (Firebase, AdMob,
  Stripe test dashboard): use it instead of asking the student, but never
  type real passwords or card numbers, never accept terms/billing; the
  student does those.
- **AdMob: test IDs only. Stripe: test mode only.** No secret in the APK.
- Test credentials live in `ACCOUNTS.md`; don't repeat them in chat.
- After each milestone: explain what was done (the student presents it) and
  what comes next.
- Big new design decisions: suggest the EGM flow (`/egm:egm-brainstorm`);
  not for small tasks.

---

## 3. Done

| Milestone | Content | Verified |
|---|---|---|
| **M0** | Firebase connected, laptop worker, FCM token + background push, Gemini and Stripe checks (Stripe refuses TND → charge in EUR, show TND) | phone |
| **M1** | Core (theme, FR/EN/AR, validators, money, errors), settings (language, theme), auth (email, Google, forgot password), splash (Lottie), shell (Drawer + BottomNavigationBar + nested Menu navigator), profile, starter rules | phone |
| **M2** | 40 seeded meals (no pork/alcohol, FR/AR names, TND prices), menu by category (TabBar, Hero), meal detail (TheMealDB recipe via http), live availability | phone + emulator |
| **M3** | sqflite cart (badge, swipe + Undo, animated total), checkout through the worker (price refresh, offline guard, validated form, profile prefill), confirmation (Lottie), orders tabs, live tracking stepper, admin orders (advance status) and meals (price/availability), full rules + tests | emulator (customer) + phone (admin) |
| **M4** | Worker pushes on each status in the customer's language, dead tokens removed, no double push after restart; `NotificationRouter` single owner of taps (app open / background / killed → tracking screen); local "order received" right after checkout replaced by the push (one tray entry per order); token deleted on logout | phone: all 3 tap paths, incl. after logout/login |

Device state at handoff: phone signed in as the test **customer**; worker
was running in the session (restart it with `npm start`).

---

## 4. Next steps

### M5 — ads and documentation (required)

Plan: design doc "Step 5 — M5 ads and documentation" (5.1–5.10).

1. **Ads (AdMob test IDs)** — check the App ID meta-data in
   `android/app/src/main/AndroidManifest.xml` and `google_mobile_ads`
   initialization first.
   - `lib/features/ads/services/ads_service.dart`: preload an
     `InterstitialAd`; `showInterstitialOnce(orderId)` after the order
     confirmation, at most once per order, never during a payment, reload
     after close; errors logged and ignored.
   - `lib/features/ads/widgets/banner_ad_widget.dart`: adaptive `BannerAd`,
     fixed height, collapses to 0 on failure, disposed with the widget.
   - `lib/features/ads/README.md`.
2. **Missing module READMEs**: `auth`, `profile`, `settings`, `shell`.
3. **Docs**: `docs/TRACEABILITY.md` (requirement → screen, files, owner,
   demo step, status), `docs/DATA_MODEL.md` (Firestore collections, sqflite
   tables, push data `{type, orderId, status, uid}`), `docs/DEMO_SCRIPT.md`
   (devices, accounts, CUJ 1 → 5 → 2 → 3 → 4 incl. push in 3 states → ads →
   bonuses, backup video), tick the 17 boxes in `docs/REQUIREMENTS.md` with
   links, update the root `README.md` (screenshots, how to run, module
   ownership, forbidden APIs, toolchain).
4. **Tests still missing**: validators (valid/invalid), money formatting
   fr/en/ar. (`recipe`, `order_status` tests exist; `widget_test.dart` is
   already gone.)
5. **Polish found in M4**: notification small icon is the default Flutter
   one (add a white monochrome drawable and set it in
   `AndroidInitializationSettings` + manifest
   `com.google.firebase.messaging.default_notification_icon`); Lahmacun
   recipe shows "Cuisine : Vietnamese" (TheMealDB data; hide or override).
6. Run on the phone, commit, explain M5.

### Bonuses (optional, after M5) — design Steps 6–8

- **B1 Offline**: recipe cache in `meal_details` (7 days, stale flag),
  offline banner, actions disabled offline. `ConnectivityService` and the
  sqflite cart already exist. Exit: CUJ 6.
- **B2 AI**: Gemini meal suggestions via the worker (request documents,
  key in `worker/.env`), with a fallback. Exit: CUJ 7.
- **B3 Card payment**: Stripe test mode via the worker (EUR charge, TND
  shown), `payments` document, order visible/pushed only once paid (the
  push decision already skips unpaid card orders). Exit: CUJ 8.

Design steps that mention Cloud Functions (`functions/...`) are rewritten
for the worker when each milestone starts (see the M3/M4 implementation
notes for how it was done).

### Before the presentation

- Rehearse with `docs/DEMO_SCRIPT.md` on the phone (customer) + a second
  device or emulator (admin), worker running on the laptop.
