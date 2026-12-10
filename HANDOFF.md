# Handoff: where the project is and what comes next

Open this file in a new Claude Code session and say:
"read HANDOFF.md and continue" (next: demo rehearsal; all requirements and bonuses are done).

Last update: 2026-12-10, after B3 (branch `develop`). All mandatory requirements and the three bonuses are done.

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
flutter test                         # 49 tests
cd worker && npm test                # 23 tests (pricing, push decision, payments)
cd worker && npm run test:rules      # 30 Firestore rules tests (emulator)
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
| **M5** | Test banner (shell) + interstitial (after confirmation, once per order); app + notification icon; cuisine names translated/corrected; sign-up name race fixed; tests for validators/money/cuisine; docs: TRACEABILITY, DATA_MODEL, DEMO_SCRIPT, all module READMEs, root README with screenshots, requirements ticked | phone (ads, icon, cuisine) |
| **B1** | Offline: 7-day recipe cache in sqflite, offline strip | emulator (Wi-Fi + data off) |
| **B2** | AI assistant: the app calls Gemini directly with the Firestore menu, keyword fallback | phone (AI answer + fallback) |
| **B3** | Stripe test card payment via the worker (`paymentRequests`, EUR at 3.4 TND/€, `payments` doc, Pay now button, 2-minute sweep: paid after app kill / failed after 30 min) | phone (paid with 4242) + sweep (failed after 30 min) |
| **M4** | Worker pushes on each status in the customer's language, dead tokens removed, no double push after restart; `NotificationRouter` single owner of taps (app open / background / killed → tracking screen); local "order received" right after checkout replaced by the push (one tray entry per order); token deleted on logout | phone: all 3 tap paths, incl. after logout/login |

Device state at handoff: phone signed in as the test **customer**; worker
was running in the session (restart it with `npm start`).

---

## 4. Next steps

### M5 — done

See the "Implementation notes (M5)" in the design doc. Open points:
- Sign-up name race fix is not re-tested on a device (needs a new account;
  ask the student before creating one).
- The demo phone must have its **ad-blocking DNS off**, or ads never load.
- First `flutter build apk` after a resource change sometimes fails with no
  message (Gradle daemon); running it again works.

### Bonuses (optional, after M5) — design Steps 6–8

- **B1 Offline**: recipe cache in `meal_details` (7 days, stale flag),
  offline banner, actions disabled offline. `ConnectivityService` and the
  sqflite cart already exist. Exit: CUJ 6.
- **B2 AI** (done): the app calls Gemini directly (key in
  `lib/bonus/ai/gemini_key.dart`, revoke before going public), with the menu
  read from Firestore, and a keyword fallback. Exit: CUJ 7.
- **B3 Card payment** (done): see `lib/bonus/payment/README.md`. Not yet
  tested on a device: closing the sheet then paying with "Payer maintenant"
  (unit and rules tests cover it). Exit: CUJ 8 passed.

Design steps that mention Cloud Functions (`functions/...`) are rewritten
for the worker when each milestone starts (see the M3/M4 implementation
notes for how it was done).

### Before the presentation

- Rehearse with `docs/DEMO_SCRIPT.md` on the phone (customer) + a second
  device or emulator (admin), worker running on the laptop.
