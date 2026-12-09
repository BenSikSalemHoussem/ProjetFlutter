# Setup guide

How to build and run the Foodorder app and its laptop worker on a new machine.

## 1. Toolchain (versions that are known to work)

| Tool | Version | Notes |
| --- | --- | --- |
| Flutter / Dart | 3.16.2 / 3.2.2 | Do not upgrade. Package versions in `pubspec.yaml` are pinned for this release. |
| JDK for Gradle | Temurin 17 | Java 21 does not work with Gradle 7.x. Run `flutter config --jdk-dir "$(/usr/libexec/java_home -v 17)"` once. Undo with `flutter config --jdk-dir ""`. |
| Gradle / AGP / Kotlin | 7.6.3 / 7.4.2 / 1.9.22 | Set in `android/gradle/wrapper/gradle-wrapper.properties` and `android/settings.gradle`. |
| Android SDK | compile/target 34, min 23 | Core library desugaring is on (needed by `flutter_local_notifications`). |
| Node.js | 20 or newer (tested on 24) | Only for the laptop worker. |
| Firebase CLI | latest (`npm install -g firebase-tools`) | `firebase login` once. |

Packages that must stay on older versions because newer ones use APIs that Flutter 3.16 does not have (`Color.r/g/b`, `WidgetState`, ...):

- `flutter_stripe` 10.2.0 (11.x needs Flutter 3.27+).

## 2. Run the app

```bash
flutter pub get
flutter run            # debug on the connected emulator or phone
flutter build apk      # release APK in build/app/outputs/flutter-apk/
```

In VS Code: open the folder, pick the device in the status bar, press F5.

The debug keystore `android/app/debug.keystore` is committed on purpose. Every
team member signs with the same key, so the single SHA-1 registered in Firebase
works for everyone's Google Sign-In:

- SHA-1 `23:A4:4E:26:FD:F4:98:49:15:D7:75:22:7F:A2:CD:49:73:46:3B:5F`
- SHA-256 `2E:20:17:DC:68:7A:D3:A9:F7:C8:2B:B5:97:12:AE:8B:32:9B:81:88:D4:0B:1A:FA:9C:FE:D9:D2:0C:BD:D4:C1`

## 3. Firebase project

- Project id `foodorder-miniprojet`, free **Spark** plan (no Blaze, no card).
- Firestore `(default)` database in `eur3`, production mode.
- Auth providers: Email/Password and Google.
- `android/app/google-services.json` and `lib/firebase_options.dart` are committed. They hold public client identifiers, not secrets.

Because the Spark plan has no Cloud Functions, all server logic runs in the
**laptop worker** (next section). See the "Decision update (2026-12-03)" in
[the design](designs/food-ordering-app.md).

## 4. Laptop worker

The worker is a Node.js program that uses the Firebase Admin SDK. It must be
running during the demo: it turns `orderRequests` into `orders`, sends push
notifications, and (later) handles Stripe and AI requests.

The team decided to commit **everything in `worker/`**, including the secrets
(`worker/service-account.json` and `worker/.env`), so a teammate only needs to
clone and run. This is only acceptable because the GitHub repository is
**private**: never make it public, and never copy these files into the app. If
the repo is ever made public, revoke the service-account key (Firebase console →
Service accounts), the Stripe key and the Gemini key at once.

1. (Already done) Firebase console → Project settings → Service accounts → **Generate new private key**, saved as `worker/service-account.json`.
2. Install and check:

```bash
cd worker
npm install
npm run check                    # Firestore write/read round trip
npm run check -- <FCM_TOKEN>     # also sends a test push to one device
```

The app prints its token in the log as `FCM_TOKEN=...`
(`adb logcat | grep FCM_TOKEN`).

3. Run the worker (keep this terminal open during the demo; orders are
   refused as "server not answering" when it is stopped):

```bash
npm start                        # orderRequests -> orders, and order status -> pushes
```

Other worker commands:

| Command | What it does |
| --- | --- |
| `npm run seed` (`-- --force`, `-- --dry-run`) | Writes `seed/menu.json` to `meals` (prices/availability kept unless `--force`) |
| `npm run make-admin -- <email>` | Gives an existing account the admin role (`--create <name>` creates a demo account first, `--revoke` removes it) |
| `npm run set-available -- <id> <true\|false>` | Flips one meal's availability |
| `npm test` | Pricing and validation unit tests |
| `npm run test:rules` | Firestore rules tests on the emulator (uses `npx firebase-tools@13.35.1`, which still runs on Java 17; firebase-tools 15 needs Java 21) |

4. Gemini (AI bonus): create a key at <https://aistudio.google.com/apikey> in a
   separate Google project with **no billing** (free tier). Put it in
   `worker/.env` (committed, private repo only):

```bash
GEMINI_API_KEY=...
# optional, default gemini-flash-lite-latest (the larger model often answers 503 "high demand")
GEMINI_MODEL=gemini-flash-lite-latest
```

```bash
npm run check:ai                 # one Gemini request from the laptop
```

5. Stripe (payment bonus, **test mode only**): Stripe account created with
   "Sign up with Google", country France (Tunisia is not a Stripe country).
   Dashboard → Developers → API keys → *Create a secret key* → "Building your
   own integration" → "Full access – except sensitive operations" (cannot move
   money out). Add both keys to `worker/.env`:

```bash
STRIPE_SECRET_KEY=rk_test_...        # secret: worker only
STRIPE_PUBLISHABLE_KEY=pk_test_...   # public: also goes in the app
```

```bash
npm run check:stripe             # creates a test PaymentIntent in TND and EUR
```

   Result (2026-12-03): **TND is refused** ("Invalid currency: tnd"), **EUR
   works**. The app charges in EUR. Test card: `4242 4242 4242 4242`, any
   future date, any CVC.

## 5. Secrets

| Secret | Where it lives | Never in |
| --- | --- | --- |
| Service-account key | `worker/service-account.json` (committed, private repo) | APK, public repo |
| Stripe secret key (`rk_test_...`) | `worker/.env` (committed, private repo) | APK, public repo |
| Gemini API key | `worker/.env` (committed, private repo) | APK, public repo |
| Stripe publishable key (`pk_test_...`) | app code | — (public by design) |

Only Stripe **test mode** and Google **test** AdMob IDs are used.
