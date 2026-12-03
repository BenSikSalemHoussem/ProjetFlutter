# Stage 9: Implementation Readiness Test (round 1)

**Target:** `docs/designs/food-ordering-app.md`, DetailedRange lines 630–1458
**Context given to reviewers:** `docs/REQUIREMENTS.md`, `concepts_brief.md`
**Standard:** `implementation-readiness-standard` (readiness and codebase reviewers); persona rules (style reviewer)
**Date:** 2026-12-03

## Reviewer Status

| Reviewer | Status | Verdict | Raw counts |
| --- | --- | --- | --- |
| `egm-implementation-readiness` (IR) | completed | Not ready | 2 Blocker, 15 Major, 16 Nit |
| `egm-codebase-details` (CD) | completed | Not ready | 2 Blocker, 19 Major, ~25 Nit |
| `egm-style` (ST) | completed | Revise | 0 Blocker, 9 Major, 14 Nit |

After merging duplicates: **2 Blockers, 24 Majors, 30 Nits**.

The **"Stage 8 fix"** column marks findings that the Stage 8 change set ([intermediate_zoom_out_report.md](intermediate_zoom_out_report.md), section D) already removes or shrinks. Those findings should be re-checked after that change set is applied, not fixed in place.

### What the reviewers checked and found correct

The codebase reviewer confirmed these as written:
- `flutter create --org tn.miniprojet --project-name foodorder` gives `tn.miniprojet.foodorder`.
- flutter_stripe needs `FlutterFragmentActivity` and an AppCompat theme. flutter_local_notifications needs core library desugaring.
- The AdMob test App ID and interstitial ID are correct.
- `PopScope`/`onPopInvoked` and the forbidden-API list match Flutter 3.16.
- The gen-l10n setup on 3.16 is correct.
- `NumberFormat.currency(name:, decimalDigits:)` is a valid call.
- These APIs exist as used: `setGlobalOptions`, `onDocumentWritten`, `sendEachForMulticast`, `getAll`, `.secret.local`, `emulators:exec`.
- The rules helpers are valid.
- The `whereIn` + `orderBy(createdAt)` index is right.
- Stripe's TND divisible-by-10 rule is stated correctly.
- The TheMealDB endpoints and `strIngredient1..20` parsing are right.
- The Stripe test cards are right.

The readiness reviewer judged these sufficient: the per-file layout of Steps 2–3, the `notifyDecision` test cases, the data model and rules helpers, the M0 failure criteria and the traceability table.

---

## 🔴 Blockers

### IB1. Milestones depend on files that later milestones create, so M1–M3 can't build or pass their exit criteria
- **IDs:** IR-B1, CD-B1, ST-M1 (partly)
- **Where:** L643–646, L763–807 (1.1, 1.6), L892–907 (1.20–1.22), L927–932 (1.26), L960–1010, L1079 (3.8), L1098 (3.10), L1190–1202, L1204–1219, L1261–1270
- **Problem:**
  - Code calls files that don't exist yet:
    - `main.dart` (M1) registers the background handler from `push_service.dart` (M4) and the Menu, Cart, Orders and Admin providers (M2–M3).
    - `AuthProvider` (M1) and splash call `PushService.registerToken` / `NotificationRouter.flushPending` (M4).
    - `AuthService.signOut` (M1) removes the FCM token (M4).
    - `AppModules` (M1) returns `CashGateway` (M3), `StripeGateway` (B3) and the cached API (B1).
    - `HomeShell` (M1) embeds the banner ad (M5) and a cart badge (M3).
    - `OrdersProvider` (M3) calls `showLocalOrderReceived` (M4). Order confirmation (M3) calls `AdsService` (M5).
  - Nothing in Step 4 calls `PushService.init()`.
  - Exit criteria ask for things that don't exist yet:
    - The M1 exit asks for CUJ 1, which includes "FCM token saved" (M4).
    - The M2 exit asks for meals from Firestore, but the seed data is in M3.
  - `firestore.rules` arrives in M3, yet M1 writes `users` and M2 reads `meals`. Whether the database starts locked or open is not said.
- **Fix:** For each milestone, say what is a stub or no-op and which later step replaces it, with explicit "(Modify)" entries. Or move each wiring line into the step that creates its target. Specifically:
  - Move `seed/menu.json`, `seed.js` and starter `firestore.rules` (users + meals) to M1/M2.
  - Make the M1 and M2 exit criteria ask only for what exists at that point.
  - Add `main.dart` (Modify: `PushService.init()`, with its position relative to `runApp`) to M4.
  - Move the deletion of `test/widget_test.dart` into M1 (see I-M17).
- **Stage 8 fix:** partly. Dropping `AppModules` removes the B1/B3 forward references. The ordering problem remains.

### IB2. Notification taps never navigate while the app is running, and can be lost on a cold start
- **IDs:** IR-B2, CD-B2, CD-M13, CD-M14, CD-M15
- **Also in:** Z-M4, CR2, C12
- **Where:** L382–388, L903 (1.21), L907 (1.22), L1210–1225 (4.1, 4.2), L1229–1233, L1246
- **Problem:**
  1. **Background and foreground taps do nothing.** `handle()` only stores a pending route. `flushPending()` runs only from splash and when `AuthProvider` first becomes ready, and neither happens again in a running app. This breaks the graded "tap opens the related screen" requirement in 2 of the 3 app states, so the M4 exit can't pass.
  2. **Cold-start race.** `AuthProvider` can flush before splash's 1.5 s minimum. Splash's `pushReplacement('/home')` then replaces the tracking screen.
  3. **Local-notification taps are undefined.**
     - There is no String payload format (for example, JSON of `{type, orderId, status}`).
     - `getNotificationAppLaunchDetails()` is never called.
     - `showLocalOrderReceived` has no route.
  4. **Routing is ambiguous.**
     - `handle()` picks `/admin/orders` "for admins" before the role is loaded.
     - Decision `kind` values are not mapped to `data.type`.
     - L388 says "dropped after login", but 4.2 keeps the route and pushes it for whoever signs in next. That user gets `permission-denied` on someone else's order.
- **Fix:**
  - `handle()` stores the raw data and immediately calls `flushPending()`.
  - `flushPending()` resolves the route at flush time, using the role, and does nothing until the shell is mounted.
  - On a cold start, splash is the only flusher: it calls `pushNamedAndRemoveUntil('/home')`, then pushes the target.
  - Specify how a static router reads `AuthProvider` (an injected reference or `rootNavigatorKey.currentContext`).
  - Specify the exact `data` map per push type and the JSON payload for local notifications.
  - Call `getNotificationAppLaunchDetails()` in `init()`.
  - On sign-out, discard the pending route.
- **Stage 8 fix:** partly. Removing the admin push (Z-M8) removes the `new_order` / admin route branch. The single-owner flush is still needed.

---

## 🟡 Major

| # | Finding | IDs | Where | Fix | Stage 8 fix |
| --- | --- | --- | --- | --- | --- |
| I-M1 | **`initialRoute: '/splash'` leaves a "not found" screen under the splash.** A leading `/` makes Flutter push `/` first, which goes to the unknown-route screen. Pressing Back on login then shows "not found" | CD-M1 | L783, L789 | Name the splash route `/`, or use `home:` | — |
| I-M2 | **The meals query needs a composite index `meals(category, name)` that isn't declared**, so it fails at runtime with `FAILED_PRECONDITION`. Also, `orders(status, createdAt)` is used by no query | IR-M3, CD-M2 | L975, L323–326, L1177 | Add the index, or order by `name` only and group in the app. Remove the unused index | Z8-N1 covers the unused index |
| I-M3 | **The folder rules contradict the call graph.** Features call other features' services and `app/`, and `core/` and `features/` read `isOffline` from `bonus/`. The always-online stub has no file. Nothing says how `meal_detail` gets its `MealDbApi` | IR-M1, CD-M8 | L257–263, L802–806, L895–903, L1060, L1088–1090, L1129, L1324–1330 | Allow feature → feature service imports, or route the calls through providers. Put the connectivity service in `core` | **Yes**: Z8-M3 moves connectivity to `core` and drops `AppModules` |
| I-M4 | **l10n "keys" can't be looked up with gen-l10n**, which generates only typed getters. Validators, `runGuarded`, the error mapper and status names all return "an l10n key". `errorMessage` has no type | IR-M2 | L837, L854–858, L862, L459 | Define an `AppMessage` enum and one `localize(AppLocalizations, AppMessage)` switch in `core/utils`. Define the validator signature, for example `String? Function(String?) required(AppLocalizations l)` | — |
| I-M5 | **Checkout orchestration is undefined.** The `checkout(...)` signature is elided, and its dependencies (Cart, Menu, gateway, Push) don't match the provider table. A provider can't show a SnackBar. `PaymentResult` is never defined. `pay(BuildContext, id)` vs `pay(id)`. The card cancel/fail branch (cart, notification, route) is unspecified. `refreshPrices` gets stuck on an unavailable line. "Retry payment" is missing from 3.12 | IR-M5, CD-M11, CD nits | L1039, L1060–1061, L1074–1080, L1091, L1394–1398, L296–301 | Write the full signature. Return a result enum the screen acts on. Write a branch table per payment method × outcome | **Yes, mostly**: Z-M7 removes `refreshPrices`; Z8-M2 defines the cancel branch and the Pay now button |
| I-M6 | **Two "order received" notifications per cash order** (local + FCM, shown by `onMessage`) | IR-M6, CD nit | L1079, L1214, L1219, L1230 | One local notification ID per `(orderId, status)` | **Yes**: Z8-M4 |
| I-M7 | **Navigation driven by sign-in state is not specified.** Where login goes, how logout gets back to `/login` and clears the stack. On sign-up, `authStateChanges` fires before the user document exists | IR-M7 | L895–925, L939 | Use `pushNamedAndRemoveUntil('/home' \| '/login')` on each auth change. `AuthProvider` listens to `users/{uid}.snapshots()` and treats a missing document as a customer | — |
| I-M8 | **Settings defaults and stored values are open.** First-launch language and theme, the stored formats, and locale sync. Push fallback is FR, but the app fallback is `en` | IR-M8, CD-M12 | L877–878, L895, L1239 | State the defaults and formats. Write the locale at user creation and on every sign-in. Use one fallback language | Partly: Z8-M5 (`registerToken` writes the locale) |
| I-M9 | **The Stripe contract is incomplete.** No `paymentIntentId` on orders. No mapping from PaymentIntent status to `paymentStatus`. Check order vs the timeout is undefined. `confirmPendingPayments` is undeclared (not in §8 or the exports). The amount check vs the rounded or converted amount is not stated | IR-M9, CD-M6, CD-M7, CD-M18 (part) | L313, L1151, L1376–1385, L1402 | Add `paymentIntentId` and a status mapping | **Yes**: Z8-M2 (drop the timeout and `confirmPendingPayments`, add `paymentIntentId`, TND % 10 in the seed and validator, so no rounding) |
| I-M10 | **The functions test scripts don't match the verification commands.** There is no `test:rules`. A bare `node --test` also runs the rules test outside the emulator. How Stripe, Gemini and Firestore are mocked is not said | IR-M10, CD-M4, ST-M3 | L1141, L1179–1188, L1356, L1387–1389, L1450–1451 | Write the exact `scripts` entries (`test` = unit files only, `test:rules`). Pass clients in as parameters to make them mockable | Partly: fewer tests once the bonus machinery is removed |
| I-M11 | **M0's backend work has no files.** The hello-world function, the Gemini ping and the Stripe curl have no files, and Step 3 then "Creates" files M0 already made | IR-M11 | L643, L662–759, L1135–1152 | Add M0 entries (`firebase init functions` in JS, `helloWorld`, a temporary `geminiPing`). Make 3.17/3.19 "Modify" and remove the M0 functions | — |
| I-M12 | **Bonus steps leave out files they modify, and Stripe and push are never initialized.** No Modify entries for `app_modules.dart`, `routes.dart`, `functions/index.js`, `config.js`, `pubspec.yaml` or `order_tracking_screen.dart`. `Stripe.publishableKey` and `applySettings()` are never set. `AppModules.init()` is undefined. The merchant name value is missing | IR-M12, CD-M5, CD-M9 | L771, L788, L802–806, L1318–1410, L1395 | Add Modify entries to steps 6–8. Say where Stripe is initialized (B3) and give the merchant name | Partly: without `AppModules`, the bonuses wire directly into named files |
| I-M13 | **The shared debug keystore is ignored by git.** Flutter's `android/.gitignore` has `**/*.keystore`. Step 0.14 edits only the root file and adds `*.jks`. The keystore parameters are not given | CD-M3 | L600, L691, L727–729, L743–745 | Modify `android/.gitignore` to add `!app/debug.keystore`. Give alias `androiddebugkey` and passwords `android`, and the matching `signingConfigs.debug` | — |
| I-M14 | **The checkout note is collected but stored nowhere** | IR-M4, CD-M10 | L1087 vs L313, L346, L1162 | Remove the field | **Yes**: Z8-N7 |
| I-M15 | **"App version" needs `package_info_plus`**, which is not in the dependencies | IR-M13, CD nit | L885 vs L670 | Use a constant in `AppConfig` | — |
| I-M16 | **The rules tests leave out the G5 cases.** Not tested: a customer editing their own order, an admin changing other fields or advancing past `delivered`, another user's `fcmTokens`, `aiUsage`, and the owner's profile happy path | IR-M14 | L1179–1184 | Add named test cases | Partly: `aiUsage` goes (Z-M10) |
| I-M17 | **`test/widget_test.dart` breaks `analyze`/`test` from M1 to M5**, because it references `MyApp` | CD-M16 | L1314–1316 | Delete it in M1 | — |
| I-M18 | **The AI fallback output is undefined.** The keyword table, the reason text per language and the zero-match rule | IR-M15 | L1347 | — | **Yes**: Z-M10 simplifies it to a category match or 3 random meals, or the error state |
| I-M19 | **Pasta may not have 8 meals without pork or alcohol** in TheMealDB. Not verified offline | CD-M17 | L1193 | State a fallback: fewer meals in that category, or a substitute category | — |
| I-M20 | **Firebase console setup is missing from Step 0 and `SETUP.md`.** Creating the Firestore database in eur3, enabling the Email and Google providers, re-downloading `google-services.json` after enabling Google, installing Node, the Firebase CLI and `gcloud`, the seed project ID, and the API key restriction | CD-M19, IR-N15, IR-N16 | L599, L747–759, L1200 | Add the steps to 0.15 | — |
| I-M21 | **`GEMINI_MODEL` has no value, and neither does the EUR conversion rate** | CD-M18 | L1145, L1378 | Record the values at M0, or say "recorded in SETUP.md at M0" | Partly (no rounding if TND) |
| I-M22 | **The lint threshold differs:** "0 errors" (L648, L681) vs "0 errors and 0 warnings" (L1452), and `avoid_print` is a warning | ST-M4, IR-N6, CD nit | L648, L681, L1452 | Pick one, everywhere | — |
| I-M23 | **The traceability table lacks the columns the exit criteria refer to.** M5 asks for "status" and "screen" columns, and L1454 puts CUJ pass/fail in a table whose rows are requirements | ST-M5 | L648, L1278, L1414–1443, L1454 | Add Status (and Screen) columns. Record CUJ results in `DEMO_SCRIPT.md` | — |
| I-M24 | **Wording errors that change meaning:** <ul><li>"no bonus code before the tag", while M0/M1 add bonus packages, flags and `meal_details`</li><li>"blocker B1" collides with bonus B1</li><li>"doesn't re-trigger" is false</li><li>"M0 failed" doesn't say whether a Blaze refusal fails M0</li><li>`! firebase login` would end up in the human-facing `SETUP.md`</li><li>Node is called both "current Node LTS" and "Cloud Functions LTS"</li><li>"day 1" vs "M3"</li></ul> | ST-M1, ST-M2, ST-M6, ST-M7, ST-M8, ST-M9, CD nits | L637, L673, L740, L751, L1032, L1138, L1248, L653–656 | Calibrate each one | Partly: Z8-M1 (Blaze paragraph), Z-M9 (`notifyResult` removed), Z8-M3 |

---

## 🟢 Nits

| # | Finding | IDs | Where | Fix |
| --- | --- | --- | --- | --- |
| N1 | The adaptive banner uses the *fixed* banner test ID, and "fixed-height container" contradicts adaptive sizing | CD | L813, L1270 | Use `ca-app-pub-3940256099942544/9214589741` and `getCurrentOrientationAnchoredAdaptiveBannerAdSize` |
| N2 | The FCM error code needs the `messaging/` prefix, and `invalid-registration-token` must also be handled | CD | L1247 | Compare `messaging/registration-token-not-registered` and `messaging/invalid-registration-token` |
| N3 | The manifest key for the AdMob App ID is not named | CD | L706 | `com.google.android.gms.ads.APPLICATION_ID` |
| N4 | The night theme's parent, the Stripe R8 rule, and the desugar and google-services versions are not given | CD | L689, L698–699, L717, L721 | `Theme.AppCompat.NoActionBar`; `-dontwarn com.stripe.android.pushProvisioning.**`; versions recorded at M0 |
| N5 | `multiDexEnabled` is unnecessary with minSdk 23 | CD | L688 | Remove it |
| N6 | `/payment-result` is never created | IR, CD | L285, L788 | Remove it |
| N7 | The foreground push is called a "data message" but is notification + data | IR, CD | L385, L1246 | Fix the wording |
| N8 | The email and phone regexes are not written out, and client and server rules differ (address max 200 only on the server) | IR, CD, ST | L839–842, L1162 | Write them once and use the same rules on both sides |
| N9 | The money tests have no expected fr/en/ar strings, and it is unclear whether "12,5" is accepted | IR | L850, L1310 | Give exact inputs and outputs |
| N10 | `placeOrder` doesn't say what to do with duplicate `mealId` lines | IR | L1162 | Merge them |
| N11 | The admin card shows "customer", but no name is stored | IR, CD | L1124, L313 | Snapshot `customerName`, or show the phone |
| N12 | Order item names are snapshotted in English only | IR | L1164 | State it, or snapshot all three languages |
| N13 | The admin push language is undefined, and a test name is vague | IR | L1239, L1253 | Moot if the admin push is removed (Z-M8). Name the fields in the test |
| N14 | "Back to menu" needs shell tab-index state | IR | L1097 | Expose `HomeShell` tab index through a provider or callback |
| N15 | `MealArgs.heroTag` for AI cards; where the root `/meal` route gets the name and price | IR, CD | L794, L1006, L1010 | Make `heroTag` nullable, and look the meal up in `MenuProvider` |
| N16 | `isStale` is not part of `Recipe` | IR, CD | L1322 | Moot under Z8-N2 (no expiry) |
| N17 | M0 checks Stripe only with curl. The brief asked to open the PaymentSheet on the phone | IR | L643 | Open the PaymentSheet in M0 to prove FragmentActivity and the AppCompat theme work |
| N18 | Node runtime is set in both `firebase.json` and `engines.node` | CD | L740, L1138 | Set it in one place |
| N19 | `canPop: false` needs `SystemNavigator.pop()` | CD | L933 | Say so |
| N20 | `ApiException`, `RecipeNotFound` and `status_stepper.dart` have no file paths | CD | L971, L981, L1104, L942 | Give paths |
| N21 | Who calls `CartRepository.clear` on logout is not stated | CD | L1024, L1449 | `CartProvider` reset |
| N22 | Column names differ between §11 and 3.2b; the AI folder layout differs between §3 and Step 7 | CD | L442 vs L1030, L250 vs L1358 | Make them match |
| N23 | Firebase error codes that fall through to the generic message are not listed | CD | L853–856 | List them, or say it is intentional |
| N24 | `.DS_Store` is missing from `.gitignore`; confirm TheMealDB `/preview` thumbnails; the repo path contains a space | CD | L743–745, L606 | Add it. Check both in M0 |
| N25 | Uncalibrated wording: "the riskiest function", "because they're harmless", "at least one failing case", "About 40 = 8 × 5" | ST | L1228, L1410, L1453, L1195 | Calibrate each |
| N26 | "When it is closed", "warm the functions, check the token" | ST | L1098, L1290 | Name the events and the actions |
| N27 | `SeriesProvider` is not defined | ST | L862 | Describe the pattern |
| N28 | "then … then" describes alternatives as a sequence; SnackBar vs button for Retry | ST | L1007, L1398 | Rephrase |
| N29 | Vague adjectives ("big Hero", "button morph", "plain words", "readable", "small list"); "Why:" that is really a usage; the M0 "Done when" cell packs five criteria into one sentence | ST | L1005, L1009, L1173, L1352, L1347, L733, L834, L643 | Make them concrete. Split the M0 criteria into a list |
| N30 | The `*Drafted with EGM*` footer | ST | L1458 | Drop it |

---

## How this fits with the earlier stages

Many Stage 9 findings sit on machinery that Stages 5 and 8 propose to delete: `AppModules`, the offline stub, `confirmPendingPayments`, the payment timeout, the admin push, `notifyResult`, the AI rate limit and keyword engine, and the checkout note. Applying the Stage 8 change set first is cheaper than fixing them in place.

Most of what remains after that is new and only shows up at implementation level:
- milestone ordering (IB1);
- the tap-routing flush (IB2);
- `initialRoute` (I-M1);
- the missing meals index (I-M2);
- l10n keys (I-M4);
- auth navigation (I-M7);
- the git-ignored keystore (I-M13);
- `widget_test.dart` (I-M17);
- Firebase console setup (I-M20);
- the wrong adaptive banner test ID (N1);
- the FCM error code prefix (N2).
