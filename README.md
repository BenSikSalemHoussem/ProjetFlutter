# Foodorder — Flutter food-ordering app (mini-projet)

Customers browse a menu of 40 meals (recipes from TheMealDB), fill a cart,
order with cash on delivery and follow the order live, with push
notifications at each step. An admin moves orders forward and edits prices
and availability. French, English and Arabic (RTL), light and dark theme,
Google test ads.

| Menu + banner | Meal detail | Checkout | Confirmation | Interstitial | Tracking |
|---|---|---|---|---|---|
| ![menu](docs/screenshots/menu.jpg) | ![detail](docs/screenshots/meal-detail.jpg) | ![checkout](docs/screenshots/checkout.jpg) | ![confirmation](docs/screenshots/confirmation.jpg) | ![ad](docs/screenshots/interstitial.jpg) | ![tracking](docs/screenshots/tracking.jpg) |

## How it works

```text
Flutter app (Provider)  ──►  Firebase (Spark, free): Auth · Firestore · FCM
        │                          ▲
        │ http                     │ Admin SDK
        ▼                          │
   TheMealDB (recipes)      Laptop worker (Node, `cd worker && npm start`)
                             - turns orderRequests into priced orders
                             - pushes order status changes (FCM)
                             - answers the AI assistant (Gemini, bonus)
```

No Cloud Functions (they need the paid Blaze plan): a Node worker on the
laptop does the trusted work. Prices are always computed by the worker,
never by the phone. Details: `docs/designs/food-ordering-app.md`.

## Run it

Full setup (Firebase, secrets, worker, devices): **`docs/SETUP.md`**.

```bash
flutter pub get
cd worker && npm install && npm start      # keep it running
flutter run -d <device>                     # or: flutter build apk --release
```

Test accounts (customer and admin): `ACCOUNTS.md`.

## Documentation

| Document | Content |
|---|---|
| `docs/REQUIREMENTS.md` | teacher's spec, ticked |
| `docs/TRACEABILITY.md` | each requirement → files → demo step |
| `docs/DEMO_SCRIPT.md` | the oral demo, step by step |
| `docs/DATA_MODEL.md` | Firestore, sqflite, push payload |
| `docs/SETUP.md` | toolchain, Firebase, worker, secrets |
| `docs/designs/food-ordering-app.md` | design, milestones, implementation notes |
| `lib/features/*/README.md` | one per module (how it works, files, how to test) |
| `HANDOFF.md` | current state and next steps |

## Modules and owners (for the oral)

| Student | Modules | Presents |
|---|---|---|
| A | auth, settings, profile, splash, `core/theme`, `core/l10n` | email + Google auth, forms, theme, FR/EN/AR + RTL, Lottie |
| B | menu, ads (banner), offline bonus | REST + FutureBuilder + ListView.builder, Hero, TabBar, nested navigation, loading/error/empty states, banner |
| C | shell, cart, orders, notifications, ads (interstitial), payment bonus | Drawer, BottomNavigationBar, named routes + arguments, push notifications, AnimatedContainer/AnimatedOpacity, interstitial |
| D | admin, `worker/`, `firestore.rules`, seed, AI bonus | Firestore model and rules, the worker, admin flow |

## Toolchain (pinned — do not upgrade)

- **Flutter 3.16.2 / Dart 3.2.2**, JDK 17, Android minSdk 23 / target 34, Node 24 for the worker.
- Package versions are pinned exactly in `pubspec.yaml`.
- APIs newer than Flutter 3.16 do not exist here: no `Color.withValues`,
  `WidgetState*`, `onPopInvokedWithResult` (use `PopScope(onPopInvoked:)`).
- `android/app/debug.keystore` is committed on purpose: everyone signs with
  the same key, so the single SHA-1 registered in Firebase works for Google
  Sign-In on every laptop.

## Tests

```bash
flutter analyze && flutter test            # 45 tests
cd worker && npm test                       # 25 tests (pricing, pushes, AI)
cd worker && npm run test:rules             # 30 Firestore rules tests (emulator)
```

## Secrets

`worker/.env` (Gemini, Stripe **test** keys) and `worker/service-account.json`
are committed because the repository is **private**. If it ever becomes
public: revoke those keys and the demo accounts first. Ads use Google's
public **test** IDs only.
