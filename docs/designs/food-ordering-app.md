# Food Ordering App (Flutter mini-project)

*   **Author:** HOUSSEM
*   **Status:** Proposed
*   **Date:** 2026-12-02

--------------------------------------------------------------------------------

## Overview

An Android app for **one restaurant**. Customers sign in, browse about 40 meals grouped in 5 categories, add meals to a cart, place an order and follow its status. They get a push notification at each status change. An **admin** account moves orders through their statuses and edits meal prices and availability.

The app is an academic mini-project. It is graded on two things:

1.  Showing every mandatory requirement in [`docs/REQUIREMENTS.md`](../REQUIREMENTS.md) in a live demo.
2.  Each of the 3–4 students explaining the part they present.

It also aims for the three bonus items: offline database, AI feature and online payment in test mode.

The app is written in Flutter 3.16.2 / Dart 3.2.2 (fixed, no upgrade), following the conventions of the teacher's TP corrections: Provider, `http`, `shared_preferences`, `sqflite`, Lottie. Data and sign-in use Firebase (Auth, Firestore, Cloud Messaging). A small Cloud Functions backend holds the secrets and the logic that must not run on the phone.

## The Problem

The real goal is not a food app. It is a **graded demo with a fixed checklist, an unknown deadline and an oral exam per student**. That turns into five concrete problems.

1.  **Every checklist item must be visible and easy to point at.** Each requirement has to appear somewhere the teacher can see it, and the presenting student has to know which screen and which file it lives in. A requirement that is "technically inside" a feature but never visible on screen may not earn its points.
2.  **Some mandatory items need a server, but the course only covers the app.**
    *   An "order confirmed" push notification has to be sent by something trusted. Google removed the old way of sending pushes with only a key in the app. The current way needs a service-account credential, which must not ship inside an APK.
    *   Stripe payments and Gemini AI calls have the same issue: their secret keys must stay on a server.
    *   So the project needs a backend (Cloud Functions on the Blaze billing plan) that the course never taught.
3.  **The toolchain is old.** Flutter 3.16.2 limits which versions of Firebase, Stripe, ads and notification packages will build. The highest-risk failures are in the Android build (Gradle, Kotlin, Java), not in Dart. They show up late unless tested first.
4.  **External accounts can block the demo for reasons outside the code.** Blaze billing may reject a card, Stripe needs a supported country to sign up, and Google Sign-In fails until each computer's SHA-1 fingerprint is registered.
5.  **One builder, several presenters.** Claude writes the code, but each student must explain "their" features. The code has to be split into parts that each make sense on their own, with documentation a student can learn from.

**Proposed solution, in one paragraph:**
- A Flutter app organised into feature modules that match a 4-student split.
- One Firestore data model with written security rules.
- One small Cloud Functions backend in plain JavaScript that:
  - places orders and computes totals from the server-side prices;
  - sends push notifications when an order's status changes;
  - creates and checks Stripe test payments;
  - runs the AI meal assistant.
- Cash on delivery is the default payment, so the mandatory part never depends on a bonus.
- A one-day "dependency spike" on Flutter 3.16.2 comes before any feature code.

## Goals

Each goal can be checked during the demo.

*   **G1 — Every mandatory requirement is demonstrable.** Each sub-item in `docs/REQUIREMENTS.md` maps to at least one named screen, one file and one demo step, in a traceability table written in the implementation plan.
*   **G2 — At least 10 distinct screens without counting any bonus screen, dialog or bottom sheet.** The plan has 15: splash, login, sign-up, forgot password, menu, meal detail, cart, checkout, order confirmation, orders, order tracking, profile edit, settings, admin orders, admin meal edit.
*   **G3 — Placing an order triggers a push.** After a customer places an order (cash), the customer's phone shows an "order received" notification. When the admin changes the status, the customer receives a push in foreground, background and when the app is closed. Tapping it opens that order's tracking screen.
*   **G4 — No secret ships in the APK.** The Stripe secret key, the Gemini API key and any Google service-account credential exist only as Cloud Functions secrets or local, git-ignored files. Firebase client config and the Stripe publishable key are allowed, because they are public by design.
*   **G5 — Clients cannot change prices or roles.** Firestore rules reject:
    *   a client creating an order;
    *   a user writing `role` on their own document;
    *   a non-admin writing `meals`.

    Order totals are computed only on the server, from the prices stored in Firestore.
*   **G6 — Language and theme survive a restart.** Switching to Arabic flips the layout to right-to-left. The chosen language and light/dark theme are still applied after the app is killed and reopened, with no flash of the wrong theme or direction.
*   **G7 — The mandatory part works with every bonus removed.** A git tag `mandatory-only` marks a build that meets G1–G6 before any bonus code. Each bonus can be removed by following written steps, without breaking that build.
*   **G8 — Bonuses, in order of risk: offline → AI → Stripe.**
    *   **Offline:** in airplane mode, the cart, already-visited meal details and past orders still display. Checkout, AI and admin edits are disabled, with a visible "offline" message.
    *   **AI:** a free-text craving in FR/EN/AR returns 1–3 meals that are on the menu, each with a one-line reason in the user's language.
    *   **Payment:** a Stripe test-card payment goes cart → payment sheet → confirmation, and writes one document in `payments`.
*   **G9 — Each module is explainable by one student.** Each feature folder has a short README: what it does, its screens, the requirements it covers, the files to open in the oral and likely questions.
*   **G10 — The risky setup is proven before features are built (milestone M0).** A release APK with every planned package builds on Flutter 3.16.2 and runs on a phone. A hello-world Cloud Function is deployed. Google Sign-In works on a real device.

## Non-Goals

*   iOS, web and desktop builds. The demo is Android only, and iOS push would need a paid Apple developer account.
*   Several restaurants, delivery drivers, live map tracking or delivery-time estimates.
*   Customers cancelling an order, refunds, promo codes, delivery fees, minimum order amounts.
*   The admin creating or deleting meals. Only price and availability can be edited, and the meal list comes from a seed script.
*   Translating recipe text (ingredients, instructions). Meal names have FR/AR versions; recipe content from TheMealDB stays in English, and this is said in the oral.
*   A Stripe webhook. Payments are checked by a server function called right after payment and again when the app starts.
*   Production concerns beyond the demo: real payments, scaling, analytics, crash reporting, app store release.
*   Architecture tools the course doesn't teach: go_router, code generation (freezed, json_serializable), Bloc/Riverpod, dependency-injection frameworks.
*   Automated test coverage targets. Testing is: `flutter analyze` with zero errors, a few unit tests for pricing and validators, Firestore rules tests in the emulator, and a written manual demo script.

## Open Questions

*   **Q1 — Deadline:** when is the presentation? This decides whether all three bonuses fit. The team asks the teacher.
*   **Q2 — Local notification fallback:** does a local notification shown when an order is placed count as "a notification triggered by an in-app action", if the Cloud Function push fails on demo day? The team asks the teacher.
*   **Q3 — Authorship:** how does the teacher check that each student built what they present? This decides how much each student must change or rewrite themselves.
*   **Q5 — Payment provider and currency:** does a Stripe test account accept TND (3-decimal currency)? If not, charge in EUR in test mode and display TND, or switch to Konnect sandbox. To be checked in M0. **Answered in M0 (2026-12-03): no.** Stripe refuses `tnd` ("Invalid currency"); a EUR test PaymentIntent works. The app charges in EUR and shows TND.
*   **Q6 — Gemini billing:** does a Gemini key created in a separate, unbilled Google Cloud project stay on the free tier when called from a Cloud Function in the billed project? To be checked in M0.

## Critical User Journeys (CUJs)

### CUJ 1: Sign up and sign in

*   **Given**: a fresh install, no account, phone online.
*   **When**: the user opens the app, sees the Lottie splash, and either signs up with email and password (validated form) or taps "Continue with Google".
*   **Then**:
    *   Invalid input shows a clear error under the field, in the current language.
    *   Firebase errors (for example "email already in use") show as a SnackBar.
    *   On success the user lands on the Menu tab.
    *   A `users/{uid}` document exists with `role` absent or set to `customer`.
    *   The device's FCM token is saved under the user.

### CUJ 2: Browse and view a meal

*   **Given**: a signed-in customer, online.
*   **When**: they swipe between category tabs, tap a meal card and open its detail.
*   **Then**:
    *   The meal picture flies into the detail screen (Hero).
    *   A spinner shows while the ingredients load from TheMealDB.
    *   The ingredients appear in a list.
    *   If the API fails, an error message with a Retry button shows instead.
    *   Price and availability come from Firestore. An unavailable meal can't be added to the cart.

### CUJ 3: Order with cash and receive a push

*   **Given**: a customer with 2 meals in the cart, online, notifications allowed.
*   **When**: they fill the checkout form (address and phone, validated), choose "Cash on delivery" and confirm.
*   **Then**:
    *   The server creates the order with the total it computed.
    *   The app shows the order confirmation screen (Lottie).
    *   An "order received" notification appears.
    *   The cart is empty.
    *   After the confirmation screen is closed, an interstitial test ad may show.

### CUJ 4: Admin moves an order and the customer follows it

*   **Given**: the admin signed in on a second device, and the customer from CUJ 3 with the app in the background or closed.
*   **When**: the admin opens the order from the admin orders screen and changes its status to "preparing".
*   **Then**:
    *   The customer's phone shows a push in the customer's chosen language.
    *   Tapping it opens the app on that order's tracking screen, after sign-in is restored.
    *   The tracking screen shows the new status with an animated step.

### CUJ 5: Switch language and theme

*   **Given**: a signed-in user on English, light theme.
*   **When**: they open Settings (from the Drawer), pick Arabic and dark theme, then kill and reopen the app.
*   **Then**:
    *   The whole UI is in Arabic and laid out right-to-left: drawer on the right, back arrows flipped.
    *   The dark theme applies.
    *   Both choices are still active after the restart.

### CUJ 6 (bonus): Use the app offline

*   **Given**: a customer who has already viewed some meal details and placed an order, then turns on airplane mode.
*   **When**: they browse the menu, open a meal they viewed before, change the cart and open their orders.
*   **Then**:
    *   All of these display.
    *   An offline banner is shown.
    *   Checkout, the AI assistant and admin edits are disabled, with a message explaining why.

### CUJ 7 (bonus): Ask the AI assistant

*   **Given**: a signed-in customer, online, UI in French.
*   **When**: they open the assistant from the Drawer and type "quelque chose d'épicé avec du poulet".
*   **Then**:
    *   Within about 15 seconds, 1–3 meal cards from the menu appear, each with a reason in French.
    *   Tapping a card opens that meal.
    *   If the AI call fails or times out, a simple keyword match still suggests meals, and a SnackBar explains.

### CUJ 8 (bonus): Pay by card in test mode

*   **Given**: a customer at checkout, online.
*   **When**: they choose "Card", the Stripe payment sheet opens, and they pay with test card 4242 4242 4242 4242.
*   **Then**:
    *   The order's `paymentStatus` becomes `paid`.
    *   A `payments/{paymentIntentId}` document records the amount, currency, order and user.
    *   The confirmation screen shows "Paid".
    *   If the app is killed mid-payment, the payment is checked again on next launch.

## Technical Plan (Architecture)

### 1. Fixed platform choices

| Choice | Value | Why / note |
|---|---|---|
| Android applicationId | `tn.miniprojet.foodorder` | Tied to `google-services.json`, SHA fingerprints, the Google OAuth client and FCM. Never renamed. |
| Firestore location | `eur3` (Europe multi-region) | Chosen by author: lowest latency from Tunisia. Permanent. |
| Cloud Functions region | `europe-west1` (Belgium) | Chosen by author. Same region family as `eur3`. Stored in one Dart constant (`AppConfig.functionsRegion`) and one JavaScript constant (`REGION`). |
| AI function region | `europe-west1`, with a planned fallback to `us-central1` | Risk accepted with option A: if Gemini answers "User location is not supported", only `aiSuggest` moves. Its region is a separate constant on both sides (`AppConfig.aiRegion`, `AI_REGION`), so moving it is a two-line change plus a redeploy. |
| Minimum Android | minSdk 23, compileSdk 34, targetSdk 34 | 23 covers what Stripe, Firebase and local notifications need, and still runs on any demo phone. |
| Build toolchain | Java 17 for Gradle; Android Gradle Plugin, Gradle and Kotlin versions fixed in M0 | Flutter 3.16.2 templates start on old Gradle, which can't run on Android Studio's bundled Java 21. The exact versions are whatever the M0 dependency spike proves, then written in the README. |
| Money | Whole numbers in **millimes** (1 TND = 1000 millimes) | Avoids decimal rounding errors. Formatted for display only, with `intl` `NumberFormat.currency` (3 decimals). |

### 2. Big picture

```text
  ┌─────────────────────────── Android phone ────────────────────────────┐
  │ Flutter app (Provider)                                               │
  │  screens ──► providers (ChangeNotifier) ──► services                 │
  │                                              │   │   │   │   │       │
  │   sqflite (cart, recipe cache) ◄─────────────┘   │   │   │   │       │
  │   shared_preferences (language, theme) ◄─────────┘   │   │   │       │
  └──────────────────────────────────────────────────────┼───┼───┼───────┘
                                                         │   │   │
   TheMealDB REST (recipe details, http) ◄───────────────┘   │   │
                                                             │   │
   Firebase:  Auth (email + Google) · Firestore · FCM ◄──────┘   │
                                                                 │
   Cloud Functions (europe-west1, JavaScript) ◄──────────────────┘
     placeOrder · onOrderWritten (push) · createPaymentIntent ·
     confirmPayment · aiSuggest
        │                 │                       │
        ▼                 ▼                       ▼
   Firestore (Admin)   FCM (send push)     Stripe test API · Gemini API
```

The app reads Firestore directly for everything it is allowed to read: meals, its own orders, its own payments, its own user document. It writes directly only to:
- its own user profile;
- its own FCM tokens;
- admin edits (order status, meal price and availability), which only an admin can make.

Anything involving money, or anything that must be trusted, goes through a callable Cloud Function.

### 3. App structure (Flutter)

Code is grouped by feature, and each feature uses the folder names from the teacher's TPs:

```text
lib/
  main.dart                  initialise Firebase, load settings, register providers, runApp
  app/
    app.dart                 MaterialApp: theme, locale, localizations, navigatorKey, onGenerateRoute
    routes.dart              route names + onGenerateRoute (arguments passed as typed objects)
    app_modules.dart         ONLY file that wires in bonus modules, behind Features flags
    features.dart            const bool flags: offline, ai, stripe (from --dart-define)
  core/
    data/app_database.dart   sqflite database (cart_items from M3; meal_details added by bonus B1)
    config/app_config.dart   regions, TheMealDB base URL, AdMob test IDs, Stripe publishable key
    theme/                   light + dark ThemeData
    l10n/                    app_en.arb, app_fr.arb, app_ar.arb (gen-l10n)
    widgets/                 AsyncView (loading / error+retry / empty), OfflineBanner, PriceText
    utils/                   validators, money formatting, Firebase error → message key
    state/async_state.dart   mixin: isLoading, errorMessage (the course pattern)
  features/
    auth/      models, services/auth_service, providers/auth_provider, screens (splash, login, sign_up, forgot_password)
    settings/  providers/settings_provider (language, theme), screens/settings_screen
    profile/   screens/profile_screen (validated edit form)
    shell/     screens/home_shell (Drawer + BottomNavigationBar + nested Navigator for Menu)
    menu/      models/meal, services/meals_service (Firestore) + mealdb_api (http), providers/menu_provider,
               screens (menu_screen with TabBar, meal_detail_screen)
    cart/      models/cart_item, services/cart_repository (interface + sqflite version, from M3),
               providers/cart_provider, screens/cart_screen
    orders/    models/order, services/orders_service, providers/orders_provider,
               screens (checkout, order_confirmation, orders with TabBar, order_tracking)
    admin/     providers/admin_provider, screens (admin_orders, admin_meal_edit)
    notifications/ services/push_service (FCM + local notifications), notification_router
    ads/       services/ads_service, widgets/banner_ad_widget
  bonus/
    offline/   connectivity_service, cached MealDb API wrapper (uses the core sqflite database)
    ai/        services/ai_service, screens/ai_assistant_screen
    payment/   payment_gateway interface lives in features/orders; stripe_gateway + payment screens here
functions/                   Cloud Functions, plain JavaScript (Node, current LTS runtime)
firestore.rules, firestore.indexes.json, firebase.json, .firebaserc
seed/menu.json               the ~40 curated meals with prices and FR/AR names
```

**Rules for dependencies between folders:**
- `bonus/` may import `features/` and `core/`.
- `features/` may import `core/` and other features' models.
- `core/` imports nothing from features.
- Only `app/app_modules.dart` imports `bonus/`.

So removing a bonus means deleting its folder, its wiring lines, its packages and its function exports.

### 4. Navigation

```text
Root Navigator (MaterialApp, named routes, global navigatorKey)
 ├─ /splash              (Lottie, decides where to go)
 ├─ /login  /signup  /forgot-password
 ├─ /home  ─► HomeShell
 │     ├─ Drawer: Settings · About · AI assistant (if flag) · Admin (if admin) · Logout
 │     ├─ BottomNavigationBar + IndexedStack:
 │     │    Menu tab  ─► NESTED Navigator (own HeroController)
 │     │                   ├─ menu        (TabBar: 5 categories)
 │     │                   └─ meal        (argument: mealId)
 │     │    Cart tab · Orders tab (TabBar: active / past) · Profile tab
 │     └─ Banner ad pinned under the IndexedStack
 ├─ /checkout
 ├─ /order-confirmation  (argument: orderId)
 ├─ /order-tracking      (argument: orderId)   ◄── notification target
 ├─ /meal               (argument: mealId; same MealDetailScreen, used when opened from outside the Menu tab, e.g. AI cards)
 ├─ /settings
 ├─ /admin/orders  /admin/meal-edit (argument: mealId)
 └─ bonus: /ai-assistant, /payment-result
```

- **Arguments:** every argument is a small typed class, for example `OrderArgs(orderId)`, read in `onGenerateRoute`.
- **Back button:** `PopScope` on the shell (the Flutter 3.16 API) pops the nested Menu navigator first, and only then leaves the app.
- **Notification targets are root routes.** They open over the shell no matter which tab is active.

### 5. State (Provider)

| Provider | Holds | Depends on |
|---|---|---|
| `SettingsProvider` | locale, themeMode; saved in shared_preferences; loaded before `runApp` | — |
| `AuthProvider` | current user, role, sign-in/up/out, Google sign-in | FirebaseAuth |
| `MenuProvider` | meals by category (Firestore stream), availability | Auth (uid) |
| `CartProvider` | cart lines (mealId, qty, price snapshot for display) | Auth (uid) → resets on logout |
| `OrdersProvider` | user's orders (stream), placeOrder call | Auth (uid) → resets on logout |
| `AdminProvider` | all orders by status, status updates, meal edits | Auth (role) |

- **Logout:** the uid-dependent providers are created with `ChangeNotifierProxyProvider` from `AuthProvider`. On logout they cancel their Firestore subscriptions and clear their data, so the next account on the same phone sees nothing from the previous one.
- **REST data on the detail screen:** uses a plain `FutureBuilder`, with the future created once in `initState`. This is the visible "FutureBuilder" requirement.

### 6. Data model (Firestore)

| Collection | Document ID | Fields (type) | Written by |
|---|---|---|---|
| `users` | uid | `displayName` (string), `email` (string), `phone` (string?), `address` (string?), `locale` ("fr"\|"en"\|"ar"), `role` ("customer"\|"admin", absent = customer), `createdAt` (timestamp) | owner (never `role`); admin role set by hand in console |
| `users/{uid}/fcmTokens` | the token | `platform` ("android"), `updatedAt` (timestamp) | owner |
| `meals` | TheMealDB `idMeal` | `name`, `nameFr`, `nameAr` (string), `category` (string), `thumbUrl` (string), `priceMillimes` (int > 0), `available` (bool), `updatedAt` | seed script; admin edits price/available only |
| `orders` | auto ID | `uid`, `items` (list of `{mealId, name, unitPriceMillimes, qty}`), `totalMillimes` (int), `address`, `phone`, `paymentMethod` ("cash"\|"card"), `status` ("received"\|"preparing"\|"on_the_way"\|"delivered"), `paymentStatus` ("none"\|"pending"\|"paid"\|"failed"), `statusTimestamps` (map status → timestamp), `createdAt`, `updatedAt`, `notifyResult` (string?, written by the push function for debugging) | `placeOrder` creates; admin updates `status`; payment functions update `paymentStatus` |
| `payments` | Stripe PaymentIntent ID | `orderId`, `uid`, `amount` (int, smallest currency unit), `currency`, `status` ("succeeded"\|"failed"\|"canceled"), `createdAt` | `confirmPayment` only |
| `aiUsage` | uid | `count` (int), `windowStart` (timestamp) | `aiSuggest` only (rate limit) |

**Order status rules:**
- Allowed moves: received → preparing → on_the_way → delivered, one step forward at a time, admin only.
- Card orders: `placeOrder` creates them with `status: "received"` and `paymentStatus: "pending"`. They are shown to the admin only once `paymentStatus` is `paid`.
- Cash orders start with `paymentStatus: "none"`.
- Unpaid card orders: if `paymentStatus` is still `pending` 30 minutes after `createdAt`, `confirmPayment` (when called on app start) marks it `failed`. A failed card order is never shown to the admin and appears in the customer's past orders as "Payment failed".

**Indexes** (committed in `firestore.indexes.json`):
- `orders(uid ==, createdAt desc)`
- `orders(status ==, createdAt desc)`
- `orders(paymentStatus ==, createdAt desc)`

### 7. Security rules (access table)

| Path | Read | Create | Update | Delete |
|---|---|---|---|---|
| `users/{uid}` | owner, admin | owner, only if `role` is absent or `"customer"` | owner, but not the `role` field; admin | nobody |
| `users/{uid}/fcmTokens/{t}` | owner | owner | owner | owner |
| `meals/{id}` | any signed-in user | nobody (seed uses Admin SDK) | admin, only `priceMillimes` (int > 0), `available` (bool), `updatedAt` | nobody |
| `orders/{id}` | owner (`uid`), admin | **nobody** (only `placeOrder`) | admin, only `status` (one step forward), `statusTimestamps`, `updatedAt` | nobody |
| `payments/{id}` | owner, admin | nobody | nobody | nobody |
| `aiUsage/{uid}` | nobody | nobody | nobody | nobody |

- **Admin check:** `isAdmin()` reads the caller's user document with `get(...).data.get('role', '') == 'admin'`, so a missing field never causes an error.
- **Admin SDK:** Cloud Functions bypass these rules. That is why every write involving money or trust goes through them.

### 8. Cloud Functions (plain JavaScript, Firebase Functions v2)

| Function | Kind | Input → Output | What it does |
|---|---|---|---|
| `placeOrder` | callable, auth required | `{items:[{mealId, qty 1–20}], address, phone, paymentMethod}` → `{orderId, totalMillimes}` | Reads each meal, rejects unknown or unavailable meals (`failed-precondition` with the meal ID) and computes the total. Writes the order with name and price snapshots. Returns the ID. |
| `onOrderWritten` | Firestore trigger on `orders/{id}` | — | Acts only on these changes: a new cash order, `paymentStatus` → `paid`, or `status` changed. Builds the push text in the customer's `locale`, sends it to every token under `users/{uid}/fcmTokens`, and deletes tokens Google reports as dead. For a new order it also notifies the admin users' tokens. Writes `notifyResult` on the order; never re-triggers itself on that field. |
| `createPaymentIntent` (bonus) | callable | `{orderId}` → `{clientSecret, paymentIntentId}` | Checks that the order belongs to the caller and is `card` + `pending`. Creates a Stripe test PaymentIntent for the **stored** total, with `metadata.orderId`. |
| `confirmPayment` (bonus) | callable | `{orderId}` → `{paymentStatus}` | Retrieves the PaymentIntent from Stripe and checks its status, amount and `metadata.orderId`. In one transaction: writes `payments/{piId}` (the ID makes repeated calls harmless) and sets the order's `paymentStatus`. Called after the payment sheet closes and on app start for any order still `pending`. |
| `aiSuggest` (bonus) | callable, region `AI_REGION` | `{text ≤ 300 chars, locale}` → `{suggestions:[{mealId, reason}] ≤ 3, source:"ai"\|"fallback"}` | Rate limit: 10 requests per user per hour. Sends the text plus the list of available meals to Gemini, asking for JSON in a fixed shape. Drops any ID not in the menu. On error or timeout (12 s), falls back to keyword matching on name and category. |

- **Secrets:** `STRIPE_SECRET_KEY` and `GEMINI_API_KEY` are Functions secrets, declared on the functions that use them.
- **Gemini key:** created in a separate Google Cloud project with no billing, to stay on the free tier (Open Question Q6).
- **Model name:** a constant in `functions/config.js`.

### 9. Key flows

**Order and push:**

```mermaid
sequenceDiagram
  participant App
  participant PO as placeOrder
  participant FS as Firestore
  participant TR as onOrderWritten
  participant FCM
  App->>PO: items, address, phone, "cash"
  PO->>FS: read meals (prices, availability)
  PO->>FS: create orders/{id} (total, status received)
  PO-->>App: orderId
  App->>App: show local "order received" notification (fallback)
  App->>App: open /order-confirmation
  FS-->>TR: order created
  TR->>FCM: push to customer tokens + admin tokens
  Note over App,FCM: later, admin sets status = preparing
  FS-->>TR: status changed
  TR->>FCM: push "Your order is being prepared" (customer locale)
  FCM-->>App: notification → tap → /order-tracking(orderId)
```

**Opening the app from a notification:**
- There are three ways a tap reaches the app:
  - `getInitialMessage()`: the app was closed.
  - `onMessageOpenedApp`: the app was in the background.
  - The local notification's tap callback: the app was in the foreground. In this case the push arrived as a data message and the app displayed it itself.
- All three call `NotificationRouter.handle(data)`, which stores the target as a pending route.
- The splash screen and `AuthProvider` clear the pending route only once the user and role are loaded. It is then pushed on the root navigator.
- If nobody is signed in, the target is dropped after login.

**Notification setup on the device:**
- A high-importance Android channel, also declared in the manifest as the default channel.
- The Android 13+ permission request.
- A top-level background handler marked `@pragma('vm:entry-point')`.
- The token is saved after login and on token refresh.
- On logout: delete the token document, then `deleteToken()`, then sign out.

**Card payment (bonus):**

```mermaid
sequenceDiagram
  participant App
  participant PO as placeOrder
  participant CPI as createPaymentIntent
  participant Stripe
  participant CP as confirmPayment
  App->>PO: items, "card"
  PO-->>App: orderId (paymentStatus pending)
  App->>CPI: orderId
  CPI->>Stripe: create PaymentIntent(stored total, metadata.orderId)
  CPI-->>App: clientSecret
  App->>Stripe: PaymentSheet (test card)
  App->>CP: orderId
  CP->>Stripe: retrieve PaymentIntent
  CP->>CP: write payments/{piId} + order paymentStatus=paid (one transaction)
  CP-->>App: paid → /order-confirmation
```

- **Payment gateways:** `PaymentGateway` has two versions, `CashGateway` (mandatory, does nothing) and `StripeGateway` (bonus). The checkout screen only calls `gateway.pay(orderId)`.
- **Currency:** EUR in test mode while the UI still shows TND (decided in M0: Stripe refuses TND; account country France because Tunisia is not a Stripe country). `STRIPE_CURRENCY=eur`.

**AI assistant (bonus):**
1. The app calls `aiSuggest(text, locale)`.
2. The function sends Gemini a prompt with the menu list and the text, plus a JSON schema for the answer.
3. It checks the returned IDs against the menu.
4. The app shows cards; tapping one opens the root `/meal` route (the same `MealDetailScreen` as inside the Menu tab).

### 10. Menu data: Firestore + TheMealDB

- **Firestore `meals` owns everything about selling:** name (EN/FR/AR), category, picture URL, price, availability.
- **TheMealDB owns recipe content:** ingredients and instructions, read with `lookup.php?i={idMeal}`.
- **Joining the two:** `idMeal` is the only link, and only the meal detail screen uses both.
- **REST requirement:** the detail screen's ingredient list is the visible `http` + `FutureBuilder` + `ListView.builder` example.
- **Parsing:** ingredients are read from the API's flat fields `strIngredient1..20` / `strMeasure1..20`, skipping empty or null slots. A response of `{"meals": null}` is shown as the "not found" empty state.

### 11. Offline (bonus) and local storage

| Data | Online source | Offline mechanism | Owner |
|---|---|---|---|
| Meals list | Firestore stream | Firestore's own offline cache | server |
| Orders | Firestore stream | Firestore's own offline cache | server |
| Recipe details | TheMealDB (http) | sqflite table `meal_details(id, json, fetchedAt)`, kept 7 days | third-party |
| Cart | — (local only) | sqflite table `cart_items(uid, mealId, qty, unitPriceMillimes, name)` | phone |
| Language, theme | — | shared_preferences | phone |

- **The cart is stored in sqflite from M3** (decided by author during reconciliation): `CartRepository` has a single implementation, `SqfliteCartRepository`, so the cart survives app restarts in the mandatory build. sqflite is therefore a **mandatory-build dependency**, not a bonus dependency. Bonus B1 adds the recipe cache, the offline banner and the offline rules on top. In the demo, the sqflite cart is shown as part of the "local database" bonus.
- **sqflite database:** opened with `version: 1` and an `onUpgrade` hook.
- **Offline detection:** `ConnectivityService` uses `connectivity_plus` only for the banner. A failed call (`SocketException`, `unavailable`) is the real signal that the phone is offline.
- **Disabled while offline:** checkout, AI and admin edits.
- **Logout:** clears that user's cart rows.
- **Pictures:** `cached_network_image` keeps already-seen meal pictures available offline.

### 12. Languages, theme, ads

- **Languages:**
  - Built with gen-l10n from three ARB files. On Flutter 3.16 the generated code is imported from `package:flutter_gen/gen_l10n/app_localizations.dart`.
  - ARB keys are prefixed by module (`auth_`, `menu_`, …) to avoid edit conflicts.
  - Layouts use `EdgeInsetsDirectional` / `AlignmentDirectional`, so Arabic mirrors correctly.
  - Prices and dates are formatted with `intl` in the current locale.
  - Status names are stored as codes (`on_the_way`) and translated through the ARB files.
- **Theme:** Material 3, light and dark `ThemeData` from one seed color. `SettingsProvider` loads the saved choice before `runApp`.
- **Ads:**
  - Google's official test App ID goes in `AndroidManifest.xml`; without it the app crashes at launch. Test unit IDs are in `AppConfig`.
  - The banner sits in the shell, under the tabs.
  - An interstitial is preloaded and shown after the order confirmation screen is closed, at most once per order. Never during payment or after a notification tap.

### 13. Package and API rules for Flutter 3.16.2

- **Packages:** every package is added during M0 with `flutter pub add`. Pub picks versions compatible with Dart 3.2, and the resolved versions are then pinned exactly in `pubspec.yaml`. Expected family:
  - Firebase core / auth / firestore / messaging / functions, all from the same release batch;
  - `google_sign_in` 6.x (not 7.x, whose API changed);
  - `intl` exactly as pinned by `flutter_localizations`;
  - provider, http, sqflite, shared_preferences, lottie, connectivity_plus, cached_network_image, flutter_local_notifications, google_mobile_ads, flutter_stripe.
- **Flutter APIs not to use** (they don't exist in 3.16): `Color.withValues` (use `withOpacity`), `WidgetStateProperty` (use `MaterialStateProperty`), `onPopInvokedWithResult` (use `onPopInvoked`), and Dart 3.3+ syntax.
- **Static check:** `flutter analyze` must report zero errors.

### 14. Module ownership (for the oral)

| Student | Modules | Requirements they present |
|---|---|---|
| A | auth, settings, profile, splash, `core/theme`, `core/l10n` | Auth (email + Google), forms, theme, multilingual/RTL, Lottie |
| B | menu, ads (banner), `bonus/offline` | REST/FutureBuilder/ListView.builder, Hero, TabBar, nested navigation, loading/error/empty states, banner, offline |
| C | shell, cart, orders, notifications, ads (interstitial), `bonus/payment` | Drawer, BottomNavigationBar, named routes + arguments, push notifications, AnimatedContainer/AnimatedOpacity, interstitial, payment |
| D | admin, `functions/`, `firestore.rules`, seed, `bonus/ai` | Firestore model and rules, Cloud Functions, admin flow, AI |

With 3 students, D's work is split: admin and rules go to C, Functions and AI go to B.

## Alternatives Considered

### Alternative A: TheMealDB as the menu, with one price per category

*   **Pros**: No seed script, no `meals` collection, no joining two sources. Category tabs come straight from `filter.php?c=`, which shows the REST requirement more.
*   **Cons**: Every meal in a category has the same price. No per-meal availability. The admin meal edit screen disappears, and with it a validated form and one of the 15 screens. The menu depends on a free third-party API being up during the demo.
*   **Reason for Rejection**: Rejected by author: per-meal prices and availability are needed for a believable restaurant, and the admin edit form helps meet the forms requirement. The REST requirement is still shown on the meal detail screen.

### Alternative B: The app writes orders itself, with its own total

*   **Pros**: No `placeOrder` function. Simpler, and closer to the TP5 style of writing to Firestore from the app.
*   **Cons**: Anyone can edit the request and pay 1 millime for any order. Security rules cannot check a total across several items: each request allows only about 10 document reads, and rules can't loop over a list of items. Orders written while offline are queued and appear later as "ghost" orders with late pushes.
*   **Reason for Rejection**: Rejected by author: it breaks goal G5 ("clients cannot change prices"), and the server is needed anyway for pushes.

### Alternative C: One combined status for order and payment

*   **Pros**: One field to read, one list of states.
*   **Cons**: Card states such as "awaiting payment" or "payment failed" get mixed into the kitchen flow. Removing the Stripe bonus would mean editing the core order flow, the rules, the admin screen and the push function.
*   **Reason for Rejection**: Rejected by author: separate `status` and `paymentStatus` keep the mandatory flow untouched when the payment bonus is added or removed (goal G7).

### Alternative D: Create the order only after the card payment succeeds

*   **Pros**: Unpaid orders never exist in Firestore, so the push trigger never sees one.
*   **Cons**: Cash and card orders follow two different paths. The PaymentIntent must hold the cart contents instead of an order ID. If the app is killed between "paid" and "order created", the customer has paid with no order on record.
*   **Reason for Rejection**: Rejected by author: one order path for both payment methods is simpler to explain. A pending order plus the `confirmPayment` re-check on app start covers the "app killed" case.

### Alternative E: An FCM topic for admin notifications

*   **Pros**: The push function sends one message to the `admins` topic instead of looking up admin tokens.
*   **Cons**: Any installed app can subscribe to any topic. A customer's app (or a modified APK) could subscribe to `admins` and receive every new order, including addresses and phone numbers.
*   **Reason for Rejection**: Rejected by author: it leaks customer data. Looking up the tokens of `role == "admin"` users is a few lines more and reaches only admins.

### Alternative F: The app sends pushes directly

*   **Pros**: No Cloud Functions, no Blaze plan.
*   **Cons**: Google shut down the old "server key" sending method. The current method needs a service-account credential, which would have to sit inside the APK, where anyone can extract it and send pushes to all users.
*   **Reason for Rejection**: Rejected by author: it ships a secret in the app (breaks goal G4).

### Alternative G: Local notifications only, no Cloud Function

*   **Pros**: Works with no backend, never fails because of billing or deploys.
*   **Cons**: It doesn't use `firebase_messaging`. A local notification can't reach the customer when the admin changes the status on another phone, so foreground/background delivery and tap-to-open from a real push can't be shown.
*   **Reason for Rejection**: Rejected by author as the main mechanism. It is kept as a backup: the app shows a local "order received" notification when an order is placed, in case the server push fails on demo day (Open Question Q2).

### Alternative H: Claude API for the AI assistant

*   **Pros**: Higher answer quality and dependable JSON output. Recommended by default for new AI features.
*   **Cons**: No free tier: every request costs money, and a card must be attached to an Anthropic account.
*   **Reason for Rejection**: Rejected by author on cost. Gemini's free tier covers a student demo. `aiSuggest` keeps the model call in one file, so the provider can be swapped later.

### Alternative I: On-device ML Kit for the AI feature

*   **Pros**: Works offline, no API key, no quota.
*   **Cons**: ML Kit does vision and text tasks (labelling, translation), not "understand a craving and pick meals". The demo would be weaker (for example labelling a food photo), and the native setup is harder on Flutter 3.16.
*   **Reason for Rejection**: Rejected by author: weaker demo, more setup risk.

### Alternative J: Hive instead of sqflite for the offline bonus

*   **Pros**: Simpler key-value API, no SQL.
*   **Cons**: The course and teacher's TPs (TP4, Lab4) use sqflite. Hive would be a new library to explain, with no gain at this size.
*   **Reason for Rejection**: Rejected by author: sqflite follows the course and is explicitly named in the bonus.

### Alternative K: Copy the meals list into sqflite

*   **Pros**: A clean install with no network shows a menu if the app was opened online once. "Offline menu" is clearly the sqflite bonus's doing.
*   **Cons**: Firestore already keeps its own offline copy of the meals. Two copies can show different prices or availability, and every admin edit would need both updated.
*   **Reason for Rejection**: Rejected by author: one rule ("Firestore caches server data; sqflite stores phone and third-party data") avoids two sources of truth.

### Alternative L: TypeScript for Cloud Functions

*   **Pros**: Type checking catches mistakes before deploy. It is the Firebase template's default.
*   **Cons**: Adds a build step and a language the course doesn't teach. One more thing the student presenting the backend must explain.
*   **Reason for Rejection**: Rejected by author: plain JavaScript is enough for five short functions and easier to present.

### Alternative M: A nested Navigator in every tab

*   **Pros**: Each tab keeps its own history.
*   **Cons**: Four navigators to manage for Back, Hero and notification routing. Only the Menu tab has a real list → detail flow.
*   **Reason for Rejection**: Rejected by author: one nested Navigator meets the requirement with less code to explain.

### Alternative N: Upgrade Flutter to the latest stable

*   **Pros**: Current versions of every package, matching the teacher's TP5 (Dart 3.5+), fewer Android build problems.
*   **Cons**: Changes the toolchain on a machine that currently works, and Dart and Flutter API changes may break things.
*   **Reason for Rejection**: Rejected by author: stay on Flutter 3.16.2. The M0 dependency spike covers the risk. If M0 fails, upgrading is the fallback.

### Alternative O: Data and functions in the US (`nam5` + `us-central1`)

*   **Pros**: Google's default setup. One region everywhere. No Gemini location restriction.
*   **Cons**: About 150 ms per request from Tunisia, and user data stored outside Europe.
*   **Reason for Rejection**: Rejected by author: chose Europe (`eur3` + `europe-west1`) for lower latency, accepting that `aiSuggest` may have to move to `us-central1`.

### Alternative P: Single European region with AI in the US from the start (`europe-west1` + `us-central1` for AI)

*   **Pros**: Low latency and no Gemini surprise.
*   **Cons**: Two regions to configure and explain from day one. Single-region storage is less resilient.
*   **Reason for Rejection**: Rejected by author: chose the multi-region option and keeps the AI region switch as a fallback, used only if needed.

### Alternative Q: A Stripe webhook to confirm payments

*   **Pros**: Stripe tells the server about the payment even if the app dies. This is the standard production method.
*   **Cons**: Needs a public HTTP function, signature checking, another secret, and Stripe dashboard setup. It is harder to show and explain in a demo.
*   **Reason for Rejection**: Rejected by author: `confirmPayment`, called after the payment sheet and again on app start, covers the demo's needs.

--------------------------------------------------------------------------------

## Non-Functional Requirements

*   **Security & privacy**:
    *   No secret in the APK or in git (goal G4).
    *   Firestore rules follow the access table, and are tested in the emulator before M3 ends.
    *   Customer addresses and phone numbers are readable only by the owner and admins.
    *   The Firebase API key is restricted in Google Cloud to the Android package and SHA fingerprints.
    *   `.gitignore` covers `functions/.secret.local`, service-account files and `*.keystore` (except the shared debug keystore, see Implementation step 0.4).
*   **Cost**:
    *   The Blaze plan has a $5 budget alert, and Artifact Registry has a cleanup policy that keeps only the last 2 function images.
    *   `aiSuggest` is rate-limited (10 requests per user per hour).
    *   No `minInstances`: functions are warmed by calling them once before the demo.
*   **Performance**:
    *   Meal pictures use TheMealDB's `/preview` small size in lists and the full size on the detail screen.
    *   The recipe API call times out after 10 s and `aiSuggest` after 12 s, each with a visible error and a Retry button.
*   **Rollout & rollback**:
    *   Each milestone is a git commit with a working APK.
    *   The `mandatory-only` tag is the rollback point if a bonus breaks the build close to the deadline.
    *   Each bonus can be removed with the steps in its README.

### Additional Resources

*   [`docs/REQUIREMENTS.md`](../REQUIREMENTS.md): the teacher's checklist.
*   [`concepts_brief.md`](../../concepts_brief.md): brainstorm and Goldfish review results.
*   Teacher's TP corrections (course conventions): `github.com/ouzss2/Flutter_TP1`, `…_TP2` to `…_TP5`, `FLutter_TP3_RestApi`, `Flutter_Lab4`.
*   TheMealDB API: `https://www.themealdb.com/api/json/v1/1/` (`lookup.php`, `filter.php`, `categories.php`).
*   Google AdMob official test IDs; Stripe test cards; FlutterFire docs for Flutter 3.16-era package versions.

### Future Improvements

*   **Stripe webhook**: replace the "check again on app start" step with server-side confirmation.
*   **Upgrade Flutter**: move to current Flutter and package versions after the grade, which removes the version pins and the forbidden-API list.
*   **Customer cancellation and delivery fees**: currently non-goals.
*   **Translated recipe text**: translate ingredients and instructions once with Gemini at seed time.

--------------------------------------------------------------------------------

## Detailed Implementation Plan

The work is done milestone by milestone. **Each milestone ends with:**
- a commit;
- a release APK that runs on the demo phone;
- a short explanation to the author of what was built and what comes next.

The `mandatory-only` git tag is created at the end of M5. No bonus code is written before it.

### Decision update (2026-12-03): no Blaze plan, laptop Node worker instead of Cloud Functions

Blaze needs a payment card and the team has none, so the project stays on the free **Spark** plan, where Cloud Functions cannot be deployed. The author chose to replace Cloud Functions with a small **Node.js worker** that runs on a team laptop.

How it works:
- The worker uses the Firebase Admin SDK with a service-account key. The key stays on the laptop as `worker/service-account.json` and is never committed (it is matched by `service-account*.json` in `.gitignore`).
- The app never calls the server directly. It writes a **request document** to Firestore. The worker listens to that collection, does the trusted work with the same pure modules the design planned for Functions (`pricing.js`, `notifyDecision.js`, `notifyText.js`), and writes the result back.

| Planned Cloud Function | Replacement |
| --- | --- |
| `placeOrder` (callable) | The app creates `orderRequests/{id}` with `{uid, items:[{mealId, qty}], address, phone, paymentMethod}`. The worker validates it, computes the total from Firestore prices, and creates `orders/{id}` with the same ID. Clients still cannot create `orders` directly. |
| `onOrderWritten` (trigger) | The worker listens to `orders` and sends the FCM pushes. |
| `createPaymentIntent` / `confirmPayment` | Request documents handled by the worker, which holds the Stripe test secret key (B3). |
| `aiSuggest` | Request documents handled by the worker, which holds the Gemini key (B2). |

Consequences:
- **The worker must be running on a laptop with internet during the demo.** If it is stopped, orders stay "Sending…" and no push is sent. The demo script starts it first.
- An order appears about one second after "Confirm" instead of instantly. The app listens for `orders/{id}` to appear.
- Requests older than 2 minutes are rejected by the worker, and checkout is disabled while offline, so a request queued offline is not processed much later.
- The Functions region question (`europe-west1`, `AI_REGION`) no longer applies: the worker runs wherever the laptop is.
- M3, M4 and B1–B3 steps that name Cloud Functions are rewritten for the worker when each milestone starts.

### Implementation notes (M1, 2026-12-03)

What M1 did differently from Step 1, and why:
- **Splash route is `/`** (not `/splash`), so no "not found" page sits under it (review finding I-M1).
- **No forward references** (review finding IB1): `main.dart` registers only `SettingsProvider` and `AuthProvider`; Menu, Cart, Orders and Admin providers are added by the milestone that creates them. `AppModules` and `Features` flags are not created yet; they arrive with the first bonus.
- **`PushService` has a minimal M1 part** (channel, background handler, `registerToken`, `removeToken`), because CUJ 1 requires the FCM token to be saved. Tap routing and foreground display stay in M4.
- **Starter `firestore.rules` deployed in M1** (users + fcmTokens only; owner-only, `role` can't be written by the client). Meals and orders rules are added in M2/M3.
- **Messages are a typed enum** (`Msg` in `core/l10n/messages.dart`) instead of string keys: validators, error mapping and `AsyncState` return a `Msg`, and widgets translate it.
- **`BottomNavigationBar`** (not Material 3 `NavigationBar`), to match the requirement's wording. Tab screens own their AppBar; the shell's Drawer is opened through `ShellScope`.
- **Splash Lottie** is a hand-made animation (`assets/lottie/splash.json`), so no third-party asset was downloaded; it can be swapped for a LottieFiles one.
- Verified on the emulator: CUJ 1 (validation errors, sign-up, `users/{uid}` without `role`, FCM token saved, Google sign-in on the release APK, logout removes the token) and CUJ 5 (Arabic RTL + dark theme survive a kill/reopen, `users.locale` updated).

### Implementation notes (M2, 2026-12-03)

What M2 did differently from Step 2 / 3.26–3.27, and why:
- **Seed script lives in the laptop worker** (`worker/src/seed.js`, `npm run seed`, `--force`, `--dry-run`) and uses the service-account key, not `functions/scripts/seed.js` with Application Default Credentials: there are no Cloud Functions on the Spark plan. It validates `seed/menu.json` before writing.
- **Seed and meals rules were done in M2** (review finding IB1), not M3: the menu cannot be tested without them. The `meals` rule: read by any signed-in user; update by an admin only, limited to `priceMillimes` (int > 0), `available` (bool) and `updatedAt`; create and delete denied.
- **`watchMeals()` orders by `name` only** and the provider groups by category: ordering by category and name would need a composite index. The list is sorted by the localized name on screen.
- **Halal filter** was checked against each recipe's ingredients and instructions (pork, bacon, ham, chorizo, wine, sherry, sake, etc.), not only the title. Pasta has exactly 8 compliant meals on TheMealDB.
- **`add_to_cart.dart`** is the single add entry point; in M2 it only shows the SnackBar. M3 replaces its body with `CartProvider.add`.
- **New `Msg.timeout`** and REST error mapping (`SocketException`/`ClientException` → network, `TimeoutException` → timeout, `ApiException` → unavailable) in `messageForError`.
- **Dev helper** `npm run set-available -- <id> <true|false>` in the worker, to test availability before the admin screen exists.
- Verified on the phone (release APK, French): menu tabs, Hero, recipe, quantity, add morph, live "Unavailable" update and disabled Add. On the emulator: offline error + Retry, Arabic RTL. Unit tests: `test/menu/`.

### Implementation notes (M3, 2026-12-03)

What M3 did differently from Step 3, and why:
- **No `functions/`**: `placeOrder` is `worker/src/orders.js` (one Firestore transaction: read request, meals and user; create `orders/{id}` with the request's id; mark the request `done` or `rejected` with a stable `errorCode`). `pricing.js` and `validate.js` are pure and unit-tested (`npm test`). `worker/src/index.js` (`npm start`) listens to `orderRequests` where `status == "pending"`.
- **Request expiry is 30 s, not 2 minutes**, and the app waits 40 s. The request also carries `clientSentAt`: a request queued offline that reaches Firestore more than 30 s after it was sent is refused too. So the worker never creates an order after the app reported "server not answering".
- **The app listens to the request document, not to `orders/{id}`**: reading a missing order fails the rules (`resource` is null), while the owner may read its own request.
- **Order lines snapshot the names in 3 languages** (`name`, `nameFr`, `nameAr`; review N12) and the order stores `customerName` for the admin card, so the admin needs no access to other users' profiles. Duplicate meal lines are merged (N10).
- **Rules** follow section 7, plus `orderRequests` (owner creates a `pending` request with an allow-listed set of fields and `createdAt == request.time`; owner reads; nobody updates/deletes). Status updates must also add exactly the new `statusTimestamps` key. 26 rules tests in `worker/test/rules.test.js` (`npm run test:rules`, with `npx firebase-tools@13.35.1` because the installed CLI 15 needs Java 21).
- **Indexes**: only `orders(uid, createdAt desc)` and `orders(paymentStatus, createdAt desc)`; the `status` index was unused (I-M2).
- **Connectivity moved to `core`** (`core/network/connectivity_service.dart`, Z8-M3): checkout and admin actions are disabled offline with a message.
- **Card payment** is not offered yet (`paymentGateways` holds only `CashGateway`; the worker accepts only `cash` until B3).
- **Forward references avoided (IB1)**: the local "order received" notification is added in M4, the interstitial ad in M5.
- **Admin role** is granted with `npm run make-admin -- <email>` (test account in `docs/TEST_ACCOUNTS.md`).
- Verified: CUJ 3 without push (emulator customer: validation errors, worker-computed total, Lottie confirmation, cart emptied, order in Active) and CUJ 4 without push (admin on the phone moved the order to "preparing"; the customer's tracking screen updated live). Admin price edit checked on the phone. Tests: 15 Flutter, 11 worker unit, 26 rules.

### Implementation notes (M4, 2026-12-09)

- **Worker, not Cloud Functions.** `onOrderWritten` is an `orders` listener in
  the laptop worker. It has no "before" state, so `decideNotifications(before,
  after)` became `decideNotification(order, now)`: push the current status
  unless it is in `notifiedStatuses` (written by the worker after sending) or
  the change is older than 10 minutes (worker restarted after a stop; recorded
  as handled, not sent). `notifyResult` keeps the last result for debugging.
- **No admin push** (Z-M8). Admin screens update live.
- **Tap routing (IB2, Z-M4).** `NotificationRouter` is the single owner. It
  stores the tap and flushes only when `HomeShell` is attached with the same
  uid as `data.uid`. The shell follows the uid in `build()`: right after a
  sign-in the profile is still loading (found on the phone: background taps
  did nothing after a logout/login). `detachShell` only clears its own
  registration.
- **Data map** of every push and local notification: `{type: "order_status",
  orderId, status, uid}`; local payload = the same map as JSON.
- **One tray entry per order:** FCM `android.notification.tag = orderId`
  (Android id 0); local notifications use the same tag and id 0, so the push
  replaces the local "order received" fallback and each new status replaces
  the previous one.
- **Verified on the phone (SM-S928B):** local + push "received", foreground
  tap, background tap after logout/login, killed-app tap → tracking screen;
  French texts from `users/{uid}.locale`.

### Implementation notes (M5, 2026-12-10)

- **Ads**: `AdsService` (singleton, `init()` not awaited in `main`) preloads
  the interstitial and shows it when the customer leaves the confirmation
  screen (either button or Back), once per order, never while
  `paymentInProgress` (for B3). The banner sits under the shell's
  IndexedStack and takes no space until loaded. Failed loads are retried
  after 5/15/45 s.
- **"Unable to obtain a JavascriptEngine" on every ad request** was an
  ad-blocking DNS on the demo phone, not the code. Before finding it we
  tried Ads SDK 23.6/24.9/25.5 and `google_mobile_ads` 5.1.0 (which needs
  Dart 3.2.3: not allowed on Flutter 3.16.2); all reverted. Kept:
  `google_mobile_ads` 4.0.0 (SDK 22.5.0), which serves test ads fine.
- **"Retour au menu"** now selects the Menu tab (`shellTabRequest`), it used
  to land on the empty cart.
- **Icons**: adaptive app icon (white fork and knife on the seed orange,
  monochrome layer for themed icons) + legacy PNGs; FCM default
  notification icon/colour in the manifest; local notifications use the same
  small icon. Samsung's shade shows the app icon, so the launcher icon was
  the visible fix.
- **Cuisine** on the meal detail is translated (FR/AR) and corrected for two
  seeded meals with a wrong TheMealDB area (`menu/models/cuisine.dart`).
- **English prices**: "TND 33.000" (intl gave "TND33.000").
- **Sign-up race fixed**: the auth listener could create the profile with an
  empty `displayName` after sign-up had saved the name (merge write); the
  listener no longer writes an empty name. Not re-tested on a device (needs
  a new test account).
- **Docs**: `docs/TRACEABILITY.md`, `docs/DATA_MODEL.md`, `docs/DEMO_SCRIPT.md`,
  READMEs for every module, root `README.md` with screenshots, requirements
  ticked. Tests: 36 Flutter (validators, money fr/en/ar, cuisine added).

### Implementation notes (B1 + B2, 2026-12-10)

- **B1 offline**: `CachedMealDbApi` (7-day sqflite cache of the raw TheMealDB
  JSON, older copy marked "Copie hors ligne du …" when the network fails),
  `OfflineBanner` at the bottom of the shell (at the top it sat under the
  status bar). No feature flag: removal steps in `lib/bonus/offline/README.md`.
  Verified on the emulator with Wi-Fi and data off.
- **B2 AI**, simplified by the author: the app calls the Gemini REST API
  directly (package `http`, no new dependency) instead of a function or the
  worker. Author's reason: academic project, simplicity first. Accepted cost:
  the key is in the APK (`lib/bonus/ai/gemini_key.dart`, revoke before going
  public) and there is no per-user quota. The menu comes from Firestore
  (MenuProvider, available meals) and is sent in the prompt;
  `responseSchema` forces JSON; ids are filtered against the menu; one retry
  on 503/429 (the free tier was "overloaded" several times during
  development); keyword fallback in FR/EN/AR. A first worker version
  (`aiRequests`) was built, then removed. `npm start` loads `worker/.env`.
  Verified on the phone: French spicy-chicken request → chicken dishes with
  French reasons.

- **B3 Stripe**, worker instead of callables: `paymentRequests/{id}`
  (`start` → PaymentIntent, `confirm` → check) answered by the worker; plain
  `fetch` to the Stripe REST API (no SDK). The account rejects
  `payment_method_types` ("managed from the Dashboard"), so intents use
  `automatic_payment_methods` with `allow_redirects=never`. EUR at a fixed
  3.4 TND/€. No app-side recovery hook: a 2-minute worker sweep replaces
  `confirmPendingPayments` (paid after app kill, failed after 30 min).
  Publishable key hardcoded in AppConfig (public) instead of `--dart-define`.
  Verified on the phone: 38 TND order paid with 4242 → 11,18 € succeeded,
  order paid, push sent; an abandoned emulator order became failed after
  30 minutes.

### Milestones and exit criteria

| # | Content | Done when |
|---|---|---|
| M0 | Dependency spike, Firebase project, accounts, worker | Release APK with **all** planned packages builds on Flutter 3.16.2 and opens on the phone; Google Sign-In returns a user on the phone; the laptop worker reads Firestore with the Admin SDK and sends an FCM push that the phone receives in the background; Stripe test key works (PaymentIntent created by curl, currency decided); Gemini key answers one request from the laptop |
| M1 | App skeleton: theme, languages, settings, auth, shell, navigation | CUJ 1 and CUJ 5 pass; all routes exist (placeholder bodies allowed for M2–M3 screens) |
| M2 | Menu, meal detail (REST), animations | CUJ 2 passes; Hero, AnimatedOpacity visible |
| M3 | Cart, checkout, `placeOrder`, orders, tracking, admin, rules, seed | CUJ 3 (without push) and CUJ 4 (without push) pass; rules tests pass |
| M4 | Push notifications end to end | CUJ 3 and CUJ 4 pass fully, including taps in all three app states |
| M5 | Ads, README/traceability, demo script → tag `mandatory-only` | Every row of the traceability table is "done"; `flutter analyze` 0 errors |
| B1 | Offline bonus | CUJ 6 passes |
| B2 | AI bonus | CUJ 7 passes, including the fallback |
| B3 | Payment bonus | CUJ 8 passes; `payments` document written |

**What counts as "M0 failed":**
- After one working day, a **mandatory** package (Firebase family, google_sign_in, google_mobile_ads, flutter_local_notifications) still can't produce a release APK that runs on the phone. The author is then asked to choose between upgrading Flutter and dropping the package's requirement.
- If only `flutter_stripe` fails, the payment bonus is dropped or moved to Konnect; this is not an M0 failure.
- Blaze billing: refused (no card). Resolved by the laptop worker decision above; not an M0 failure.

### Target Files to Create/Modify

Paths are relative to the repo root. "Create" means a new file, "Modify" an existing or generated one. No code is written in this document.

#### Step 0 — M0 setup

##### 0.1 `pubspec.yaml` (Create, via `flutter create`, then Modify)
*   **Type / Scope**: Flutter project manifest.
*   **Proposed Changes**:
    *   Created by `flutter create --org tn.miniprojet --project-name foodorder --platforms android .`.
    *   Dependencies added with `flutter pub add` and then pinned to the exact versions resolved (copied from `pubspec.lock`):
        *   Firebase: `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging`, `cloud_functions`.
        *   Other: `google_sign_in` (6.x), `provider`, `http`, `intl` (version forced by `flutter_localizations`), `flutter_localizations` (sdk), `shared_preferences`, `lottie`, `cached_network_image`, `flutter_local_notifications`, `google_mobile_ads`, `sqflite`, `path`, `connectivity_plus`, `flutter_stripe`.
    *   `flutter: generate: true` for gen-l10n.
    *   Asset folders `assets/lottie/` and `assets/images/`.
    *   Why: one tested package set (blocker B1).

##### 0.2 `pubspec.lock` (Create, committed)
*   **Type / Scope**: lock file.
*   **Proposed Changes**: committed so every machine resolves the same versions.

##### 0.3 `analysis_options.yaml` (Modify)
*   **Type / Scope**: lints.
*   **Proposed Changes**: keep `flutter_lints`. Add `prefer_const_constructors` as info and `avoid_print` as warning. Why: `flutter analyze` with 0 errors is a release check.

##### 0.4 `android/app/build.gradle` (Modify)
*   **Type / Scope**: Android build.
*   **Proposed Changes**:
    *   `namespace` and `applicationId` = `tn.miniprojet.foodorder`.
    *   minSdk 23, compileSdk 34, targetSdk 34.
    *   `multiDexEnabled true`.
    *   Core library desugaring enabled, plus the `desugar_jdk_libs` dependency (required by flutter_local_notifications).
    *   The `com.google.gms.google-services` plugin applied.
    *   The debug signing config points to the shared `android/app/debug.keystore`, so every team machine has the same SHA-1.
    *   Release build signed with the same debug key (demo only, said in README).
    *   `proguard-rules.pro` referenced.

##### 0.5 `android/settings.gradle`, `android/build.gradle`, `android/gradle/wrapper/gradle-wrapper.properties`, `android/gradle.properties` (Modify)
*   **Type / Scope**: Gradle toolchain.
*   **Proposed Changes**:
    *   Android Gradle Plugin, Kotlin and Gradle versions raised to the lowest set that builds every package in M0. Expected: AGP 7.4.x or 8.1.x, Gradle 7.6 / 8.x, Kotlin 1.9.x.
    *   Google services plugin declared.
    *   `org.gradle.java.home` is NOT committed. Each machine runs `flutter config --jdk-dir <JDK 17>` instead, as described in `docs/SETUP.md`.

##### 0.6 `android/app/src/main/AndroidManifest.xml` (Modify)
*   **Type / Scope**: Android manifest.
*   **Proposed Changes**:
    *   Permissions: `INTERNET`, `POST_NOTIFICATIONS`.
    *   `meta-data` for the AdMob test App ID `ca-app-pub-3940256099942544~3347511713`.
    *   `meta-data` `com.google.firebase.messaging.default_notification_channel_id` = `orders_channel`.
    *   Activity `launchMode="singleTop"`, so a notification tap reuses the running app.
    *   App label "Foodorder".

##### 0.7 `android/app/src/main/kotlin/tn/miniprojet/foodorder/MainActivity.kt` (Modify)
*   **Type / Scope**: Android entry.
*   **Proposed Changes**: extend `FlutterFragmentActivity` instead of `FlutterActivity` (required by flutter_stripe).

##### 0.8 `android/app/src/main/res/values/styles.xml`, `android/app/src/main/res/values-night/styles.xml` (Modify)
*   **Type / Scope**: Android themes.
*   **Proposed Changes**: `LaunchTheme` and `NormalTheme` inherit from `Theme.AppCompat` (`Theme.AppCompat.Light.NoActionBar` in light mode). Both files are needed because dark mode uses `values-night`. Required by flutter_stripe.

##### 0.9 `android/app/proguard-rules.pro` (Create)
*   **Type / Scope**: release shrinker rules.
*   **Proposed Changes**: keep rules for Stripe and Firebase classes, so release builds don't strip them.

##### 0.10 `android/app/google-services.json` (Create, downloaded from the Firebase console)
*   **Type / Scope**: Firebase Android config (not a secret).
*   **Proposed Changes**: Firebase project with an Android app `tn.miniprojet.foodorder` and the shared keystore's SHA-1 and SHA-256 registered. Downloaded again after adding the fingerprints.

##### 0.11 `android/app/debug.keystore` (Create, committed)
*   **Type / Scope**: shared debug signing key.
*   **Proposed Changes**: generated once with `keytool`. Committed on purpose so every student's build has the SHA-1 registered for Google Sign-In. README states this is acceptable only for a demo.

##### 0.12 `lib/firebase_options.dart` (Create)
*   **Type / Scope**: Firebase Dart options.
*   **Proposed Changes**: generated by `flutterfire configure` if the CLI runs on Dart 3.2. Otherwise written by hand from `google-services.json` values (Android only). Why: `Firebase.initializeApp(options: …)`.

##### 0.13 `firebase.json`, `.firebaserc` (Create)
*   **Type / Scope**: Firebase CLI config.
*   **Proposed Changes**:
    *   Project alias `default`.
    *   Firestore rules and indexes paths.
    *   Functions source `functions`, runtime set to the current Node LTS.
    *   Emulators: auth, firestore, functions.

##### 0.14 `.gitignore` (Modify)
*   **Type / Scope**: git.
*   **Proposed Changes**: add `functions/node_modules/`, `functions/.secret.local`, `*.env.local`, `service-account*.json`, `/build/`, and `*.jks` (release keys).

##### 0.15 `docs/SETUP.md` (Create)
*   **Type / Scope**: documentation.
*   **Proposed Changes**: a step-by-step setup guide:
    *   JDK 17 and `flutter config --jdk-dir`;
    *   Firebase CLI login (`! firebase login`, run by the user);
    *   Blaze plan, $5 budget alert and Artifact Registry cleanup;
    *   registering SHA fingerprints;
    *   creating the Stripe test account and the Gemini key (separate unbilled project);
    *   setting secrets with `firebase functions:secrets:set`;
    *   running the seed script;
    *   making a user admin in the console;
    *   `--dart-define` flags (`STRIPE_PK`, `FEATURE_OFFLINE`, `FEATURE_AI`, `FEATURE_STRIPE`);
    *   the exact toolchain versions found in M0.

#### Step 1 — M1 app skeleton (owner: A for auth/settings/theme/l10n, C for shell/routes)

##### 1.1 `lib/main.dart` (Modify)
*   **Type / Scope**: app entry.
*   **Proposed Changes**:
    1.  `WidgetsFlutterBinding.ensureInitialized`.
    2.  `Firebase.initializeApp`.
    3.  Register the FCM background handler (top-level function from `push_service.dart`).
    4.  `SettingsProvider.load()` from shared_preferences, before `runApp`, so there's no theme or direction flash.
    5.  `MobileAds.instance.initialize()`.
    6.  `AppModules.init()` for bonuses.
    7.  `runApp(MultiProvider(...))` with Settings, Auth, and the proxy providers Menu, Cart, Orders and Admin.

##### 1.2 `lib/app/app.dart` (Create)
*   **Type / Scope**: root widget.
*   **Proposed Changes**: `MaterialApp` with:
    *   `navigatorKey` (global, in `routes.dart`);
    *   `theme`, `darkTheme`, and `themeMode` from SettingsProvider;
    *   `locale` from SettingsProvider;
    *   `supportedLocales` en/fr/ar;
    *   `localizationsDelegates` (AppLocalizations plus the 3 Global delegates);
    *   `onGenerateRoute`;
    *   `initialRoute: /splash`.

##### 1.3 `lib/app/routes.dart` (Create)
*   **Type / Scope**: navigation.
*   **Proposed Changes**:
    *   Route name constants: `/splash`, `/login`, `/signup`, `/forgot-password`, `/home`, `/meal`, `/checkout`, `/order-confirmation`, `/order-tracking`, `/settings`, `/admin/orders`, `/admin/meal-edit`, `/ai-assistant`.
    *   `onGenerateRoute` reads typed arguments and returns `MaterialPageRoute`. An unknown route gives a "not found" screen.
    *   `rootNavigatorKey`.

##### 1.4 `lib/app/route_args.dart` (Create)
*   **Type / Scope**: argument classes.
*   **Proposed Changes**: `MealArgs(mealId, heroTag)` and `OrderArgs(orderId)`. Why: the "passing arguments" requirement, with types.

##### 1.5 `lib/app/features.dart` (Create)
*   **Type / Scope**: feature flags.
*   **Proposed Changes**: `Features.offline`, `.ai` and `.stripe`, read with `bool.fromEnvironment` (default false until each bonus is done).

##### 1.6 `lib/app/app_modules.dart` (Create)
*   **Type / Scope**: bonus wiring.
*   **Proposed Changes**: the only file importing `lib/bonus/`. It provides:
    *   `mealDbApi()`: plain, or cached;
    *   `paymentGateways()`: `[CashGateway]`, plus `StripeGateway` if `Features.stripe`;
    *   `drawerExtras()`: the AI entry if `Features.ai`;
    *   `extraRoutes()`.

##### 1.7 `lib/core/config/app_config.dart` (Create)
*   **Type / Scope**: constants.
*   **Proposed Changes**:
    *   `functionsRegion = 'europe-west1'`, `aiRegion = 'europe-west1'`.
    *   `mealDbBaseUrl`.
    *   AdMob test unit IDs: banner `ca-app-pub-3940256099942544/6300978111`, interstitial `ca-app-pub-3940256099942544/1033173712`.
    *   `stripePublishableKey` from `String.fromEnvironment('STRIPE_PK')`.
    *   `notificationChannelId = 'orders_channel'`.

##### 1.8 `lib/core/theme/app_theme.dart` (Create)
*   **Type / Scope**: theming.
*   **Proposed Changes**: `AppTheme.light` / `AppTheme.dark` with Material 3 and `ColorScheme.fromSeed` (one brand color), plus shared input decoration, card and button styles.

##### 1.9 `l10n.yaml` (Create)
*   **Type / Scope**: gen-l10n config.
*   **Proposed Changes**: `arb-dir: lib/core/l10n`, `template-arb-file: app_en.arb`, `output-localization-file: app_localizations.dart`, synthetic package (Flutter 3.16 default).

##### 1.10 `lib/core/l10n/app_en.arb`, `app_fr.arb`, `app_ar.arb` (Create)
*   **Type / Scope**: translations.
*   **Proposed Changes**:
    *   Every UI string, with keys prefixed by module (`auth_`, `menu_`, `cart_`, `orders_`, `admin_`, `settings_`, `common_`, `error_`, `status_`).
    *   Validator messages.
    *   Firebase error messages.
    *   Status names.
    *   Plurals for item counts (Arabic has its own plural forms).
    *   Grown in each milestone.

##### 1.11 `lib/core/utils/validators.dart` (Create)
*   **Type / Scope**: form validation.
*   **Proposed Changes**: pure functions that return an error-message key or null:
    *   `required`;
    *   `email` (simple pattern);
    *   `password` (8+ chars, at least one letter and one digit);
    *   `confirmPassword`;
    *   `tunisianPhone` (8 digits, optional `+216`);
    *   `address` (min 10 chars);
    *   `priceTnd` (positive, up to 3 decimals, ≤ 999.999).

    Used by every form. Why: "clear error messages" in every form.

##### 1.12 `lib/core/utils/money.dart` (Create)
*   **Type / Scope**: money helpers.
*   **Proposed Changes**: `formatMillimes(int, locale)` using `NumberFormat.currency(name: 'TND', decimalDigits: 3)`, and `parseTndToMillimes(String)`, used by the admin price form.

##### 1.13 `lib/core/utils/firebase_error_messages.dart` (Create)
*   **Type / Scope**: error mapping.
*   **Proposed Changes**: maps `FirebaseAuthException` and `FirebaseFunctionsException` codes to l10n keys:
    *   `invalid-credential`, `email-already-in-use`, `weak-password`, `too-many-requests`, `network-request-failed`;
    *   `failed-precondition` (unavailable meal), `permission-denied`, `unavailable`, `resource-exhausted` (AI limit).

    Anything else maps to a generic message.

##### 1.14 `lib/core/state/async_state.dart` (Create)
*   **Type / Scope**: provider helper.
*   **Proposed Changes**: a mixin on `ChangeNotifier` with `isLoading`, `errorMessage` and `runGuarded(Future fn)`, which sets loading, catches errors, stores a message key and notifies. This is the course pattern from `SeriesProvider`, written once.

##### 1.15 `lib/core/widgets/async_view.dart` (Create)
*   **Type / Scope**: shared UI.
*   **Proposed Changes**: `AsyncView(isLoading, error, isEmpty, onRetry, emptyMessage, emptyLottie, child)`. It shows a `CircularProgressIndicator`, an error with a Retry button, an empty state (small Lottie + text), or the child. Why: the "loading, empty and error states" requirement, used everywhere.

##### 1.16 `lib/core/widgets/price_text.dart`, `lib/core/widgets/meal_image.dart` (Create)
*   **Type / Scope**: shared UI.
*   **Proposed Changes**:
    *   `PriceText`: formats millimes in the current locale.
    *   `MealImage`: `CachedNetworkImage` with placeholder and error icon, and an optional `/preview` URL suffix.

##### 1.17 `lib/features/settings/providers/settings_provider.dart` (Create)
*   **Type / Scope**: state.
*   **Proposed Changes**:
    *   `locale` and `themeMode`; `load()`, `setLocale()` and `setThemeMode()` save to shared_preferences (keys `settings.locale`, `settings.theme`).
    *   When the user is signed in, `setLocale` also writes `users/{uid}.locale`, so pushes come in the right language.

##### 1.18 `lib/features/settings/screens/settings_screen.dart` (Create)
*   **Type / Scope**: screen #13.
*   **Proposed Changes**:
    *   Language picker (radio list FR/EN/AR).
    *   Theme switch with an AnimatedContainer preview swatch.
    *   App version.
    *   Also reachable from the Drawer.

##### 1.19 `lib/features/auth/models/app_user.dart` (Create)
*   **Type / Scope**: model.
*   **Proposed Changes**: `uid`, `displayName`, `email`, `phone`, `address`, `locale`, `isAdmin`, plus `fromFirestore` / `toFirestore`. `toFirestore` never includes `role`.

##### 1.20 `lib/features/auth/services/auth_service.dart` (Create)
*   **Type / Scope**: Firebase Auth wrapper.
*   **Proposed Changes**:
    *   `signInWithEmail`, `signUpWithEmail` (also creates `users/{uid}` without `role`), `signInWithGoogle` (google_sign_in 6.x; a null result is a cancel and returns null with no error; creates `users/{uid}` if missing), `sendPasswordReset`, `signOut`.
    *   On sign-out: remove the FCM token, then call `GoogleSignIn().signOut()` and `FirebaseAuth.signOut()`.

##### 1.21 `lib/features/auth/providers/auth_provider.dart` (Create)
*   **Type / Scope**: state.
*   **Proposed Changes**:
    *   Listens to `authStateChanges`, then loads `users/{uid}`.
    *   Exposes `user`, `isAdmin`, `isReady` (auth and role known), plus the auth actions using `AsyncState`.
    *   When ready, calls `PushService.registerToken(uid)` and `NotificationRouter.flushPending()`.

##### 1.22 `lib/features/auth/screens/splash_screen.dart` (Create)
*   **Type / Scope**: screen #1.
*   **Proposed Changes**: Lottie animation (`assets/lottie/splash.json`). Waits for `AuthProvider.isReady` (minimum 1.5 s), then replaces with `/home` or `/login`. Then `NotificationRouter.flushPending()`.

##### 1.23 `lib/features/auth/screens/login_screen.dart` (Create)
*   **Type / Scope**: screen #2.
*   **Proposed Changes**:
    *   `Form` with email and password (`TextFormField` + validators, show/hide password).
    *   Login button showing a spinner while loading.
    *   "Continue with Google" button.
    *   Links to sign-up and forgot password.
    *   Errors as SnackBar.
    *   AnimatedOpacity fade-in of the form.

##### 1.24 `lib/features/auth/screens/sign_up_screen.dart` (Create)
*   **Type / Scope**: screen #3.
*   **Proposed Changes**: `Form` with name, email, password and confirm password, all validated. On success, goes to `/home`.

##### 1.25 `lib/features/auth/screens/forgot_password_screen.dart` (Create)
*   **Type / Scope**: screen #4.
*   **Proposed Changes**: email `Form`, then `sendPasswordReset`, then a SnackBar plus a success state.

##### 1.26 `lib/features/shell/screens/home_shell.dart` (Create)
*   **Type / Scope**: shell (not counted as a screen).
*   **Proposed Changes**:
    *   `Scaffold` with the `AppDrawer`.
    *   `BottomNavigationBar` (Menu, Cart with item-count badge, Orders, Profile).
    *   An `IndexedStack` of the 4 tabs, with the banner ad underneath.
    *   `PopScope(canPop: false, onPopInvoked:)`: pops the Menu tab's nested navigator if it can; otherwise switches to the Menu tab; otherwise exits.

##### 1.27 `lib/features/shell/widgets/app_drawer.dart` (Create)
*   **Type / Scope**: Drawer.
*   **Proposed Changes**:
    *   Header with user name and email.
    *   Entries: Settings, Admin (only if `isAdmin`), the AI assistant (if the flag is on), About (`showAboutDialog`), Logout (with a confirm dialog).
    *   The theme toggle icon is also in the AppBar actions.

##### 1.28 `lib/features/shell/widgets/menu_tab_navigator.dart` (Create)
*   **Type / Scope**: nested navigation.
*   **Proposed Changes**:
    *   A `Navigator` with its own `GlobalKey`, `observers: [HeroController()]` and `onGenerateRoute` for `menu` and `meal`.
    *   Its key is exposed to `HomeShell` for Back handling.
    *   Why: the "nested navigation" requirement, with Hero still working.

##### 1.29 `lib/features/profile/services/profile_service.dart`, `lib/features/profile/screens/profile_screen.dart` (Create)
*   **Type / Scope**: screen #12 (Profile tab).
*   **Proposed Changes**:
    *   Shows the email.
    *   Validated `Form` for display name, phone and address, saved to `users/{uid}`.
    *   The address and phone prefill the checkout form.

##### 1.30 `assets/lottie/splash.json`, `success.json`, `empty.json`, `assets/lottie/LICENSES.md` (Create)
*   **Type / Scope**: animation assets.
*   **Proposed Changes**: 3 free Lottie animations from LottieFiles (Lottie Simple License), bundled as local files. Their source URLs are recorded in `LICENSES.md`.

#### Step 2 — M2 menu and REST (owner: B)

##### 2.1 `lib/features/menu/models/meal.dart` (Create)
*   **Type / Scope**: model.
*   **Proposed Changes**: `id`, `name`, `nameFr`, `nameAr`, `category`, `thumbUrl`, `priceMillimes`, `available`, plus `localizedName(locale)` and `fromFirestore`.

##### 2.2 `lib/features/menu/models/recipe.dart` (Create)
*   **Type / Scope**: model.
*   **Proposed Changes**:
    *   `Recipe(id, instructions, area, youtubeUrl, ingredients: List<Ingredient(name, measure)>)`.
    *   `Recipe.fromMealDbJson` reads `strIngredient1..20` and `strMeasure1..20`, skipping null or empty values.
    *   `{"meals": null}` → `RecipeNotFound`.

##### 2.3 `lib/features/menu/services/meals_service.dart` (Create)
*   **Type / Scope**: Firestore access.
*   **Proposed Changes**: `watchMeals()` streams `meals` ordered by category and name, and `getMeal(id)`. The admin version of the update lives in AdminProvider.

##### 2.4 `lib/features/menu/services/meal_db_api.dart` (Create)
*   **Type / Scope**: REST client.
*   **Proposed Changes**:
    *   `abstract class MealDbApi { Future<Recipe> getRecipe(String id); }`.
    *   `HttpMealDbApi` uses `http.get` on `lookup.php?i=`, with a 10 s timeout. A non-200 response throws `ApiException(statusCode)`, and `SocketException` / `TimeoutException` are mapped to an offline / timeout error.

##### 2.5 `lib/features/menu/providers/menu_provider.dart` (Create)
*   **Type / Scope**: state.
*   **Proposed Changes**: subscribes to `watchMeals()` and exposes `mealsByCategory` (Map), `categories` (fixed order: Beef, Chicken, Seafood, Pasta, Dessert), and `isLoading` / `errorMessage`. Reset on logout.

##### 2.6 `lib/features/menu/screens/menu_screen.dart` (Create)
*   **Type / Scope**: screen #5.
*   **Proposed Changes**:
    *   `DefaultTabController` + `TabBar` with 5 category tabs (scrollable).
    *   Each tab is a `ListView.builder` of `MealCard`, wrapped in `AsyncView`.
    *   Tapping a card pushes `meal` on the nested navigator with `MealArgs`.

##### 2.7 `lib/features/menu/widgets/meal_card.dart` (Create)
*   **Type / Scope**: widget.
*   **Proposed Changes**:
    *   `Hero(tag: 'meal-${id}')` around the image.
    *   Localized name and price.
    *   An "Unavailable" chip that greys out the card through AnimatedOpacity.
    *   A quick-add button.

##### 2.8 `lib/features/menu/screens/meal_detail_screen.dart` (Create)
*   **Type / Scope**: screen #6.
*   **Proposed Changes**:
    *   A big Hero image.
    *   Name and price from Firestore.
    *   A `FutureBuilder<Recipe>`, with the future created in `initState` from `MealDbApi`. It shows a spinner, then an error with Retry, then an ingredients `ListView.builder` and the instructions.
    *   A quantity selector (1–20).
    *   "Add to cart", disabled when unavailable, which confirms with a SnackBar plus an AnimatedContainer button morph.
    *   Used both in the nested navigator and in the root `/meal` route.

##### 2.9 `lib/features/menu/README.md` (Create)
*   **Type / Scope**: module doc for student B.
*   **Proposed Changes**: what it does, its screens, requirements covered (with file:line pointers), likely questions ("why FutureBuilder here and Provider elsewhere?").

#### Step 3 — M3 orders, admin, backend (owners: C for app, D for admin/backend)

##### 3.1 `lib/features/cart/models/cart_item.dart` (Create)
*   **Type / Scope**: model.
*   **Proposed Changes**: `mealId`, `name`, `unitPriceMillimes` (display snapshot), `qty`, and `lineTotal`.

##### 3.2 `lib/features/cart/services/cart_repository.dart` (Create)
*   **Type / Scope**: interface + mandatory implementation.
*   **Proposed Changes**: `abstract class CartRepository { load(uid); save(uid, items); clear(uid); }` plus `SqfliteCartRepository`, which uses the `cart_items` table from `lib/core/data/app_database.dart`. `save` replaces the rows for that uid inside a transaction. On logout, `clear(uid)` runs.

##### 3.2b `lib/core/data/app_database.dart` (Create)
*   **Type / Scope**: sqflite database (mandatory from M3).
*   **Proposed Changes**:
    *   Opens `foodorder.db`, version 1.
    *   `onCreate` creates `cart_items(uid TEXT, meal_id TEXT, name TEXT, unit_price INTEGER, qty INTEGER, PRIMARY KEY(uid, meal_id))` and `meal_details(id TEXT PRIMARY KEY, json TEXT, fetched_at INTEGER)`. Both tables are created up front, so B1 needs no schema migration.
    *   An empty `onUpgrade` hook for later.
    *   Why: the author chose to store the cart in sqflite from day 1.

##### 3.3 `lib/features/cart/providers/cart_provider.dart` (Create)
*   **Type / Scope**: state.
*   **Proposed Changes**:
    *   `items`, `add` (merging the same meal and capping quantity at 20), `setQty`, `remove`, `clear`, `totalMillimes`, `count`.
    *   Saved through `CartRepository` on every change.
    *   `refreshPrices(menu)` updates snapshots and returns whether anything changed.
    *   Reset on logout.

##### 3.4 `lib/features/cart/screens/cart_screen.dart` (Create)
*   **Type / Scope**: screen #7 (Cart tab).
*   **Proposed Changes**:
    *   `ListView.builder` of lines with quantity +/- and swipe-to-delete (`Dismissible` + an Undo SnackBar).
    *   Empty state with Lottie.
    *   An AnimatedContainer total bar.
    *   "Checkout" pushes `/checkout` on the root navigator.

##### 3.5 `lib/features/orders/models/order_status.dart`, `lib/features/orders/models/order.dart` (Create)
*   **Type / Scope**: models.
*   **Proposed Changes**:
    *   `enum OrderStatus { received, preparing, onTheWay, delivered }`, with a `code` mapped to snake_case and a `next` getter.
    *   `enum PaymentStatus { none, pending, paid, failed }`.
    *   `Order` with all fields from the data model, plus `fromFirestore`.

##### 3.6 `lib/features/orders/services/payment_gateway.dart` (Create)
*   **Type / Scope**: interface + cash implementation.
*   **Proposed Changes**:
    *   `abstract class PaymentGateway { String method; String labelKey; Future<PaymentResult> pay(BuildContext, String orderId); }`.
    *   `CashGateway.pay` returns success immediately.

##### 3.7 `lib/features/orders/services/orders_service.dart` (Create)
*   **Type / Scope**: Firestore + Functions.
*   **Proposed Changes**:
    *   `placeOrder(items, address, phone, method)` calls the `placeOrder` callable through `FirebaseFunctions.instanceFor(region: AppConfig.functionsRegion)`.
    *   `watchMyOrders(uid)` is ordered by `createdAt desc`.
    *   `watchOrder(id)`.

##### 3.8 `lib/features/orders/providers/orders_provider.dart` (Create)
*   **Type / Scope**: state.
*   **Proposed Changes**:
    *   `activeOrders` (not delivered and not failed) and `pastOrders`.
    *   `checkout(...)`:
        1.  Refresh prices; if they changed, show a SnackBar and stop.
        2.  `placeOrder`.
        3.  `gateway.pay`.
        4.  Clear the cart.
        5.  Show the local "order received" notification.
        6.  Return the orderId.
    *   Reset on logout.

##### 3.9 `lib/features/orders/screens/checkout_screen.dart` (Create)
*   **Type / Scope**: screen #8.
*   **Proposed Changes**:
    *   Order summary.
    *   Validated `Form`: address and phone (prefilled from the profile), and an optional note (max 200 characters).
    *   Payment method radio list from `AppModules.paymentGateways()`.
    *   "Place order" with a spinner.
    *   Disabled with an explanation when offline.
    *   On success, `pushReplacementNamed('/order-confirmation', OrderArgs)`.

##### 3.10 `lib/features/orders/screens/order_confirmation_screen.dart` (Create)
*   **Type / Scope**: screen #9.
*   **Proposed Changes**:
    *   Success Lottie, order number, total, payment status.
    *   Buttons: "Track order" → `/order-tracking`, and "Back to menu".
    *   When it is closed, `AdsService.showInterstitialOnce(orderId)`.

##### 3.11 `lib/features/orders/screens/orders_screen.dart` (Create)
*   **Type / Scope**: screen #10 (Orders tab).
*   **Proposed Changes**: `TabBar` (Active / Past), each with a `ListView.builder` in `AsyncView`. Tapping an order opens `/order-tracking`.

##### 3.12 `lib/features/orders/screens/order_tracking_screen.dart` + `widgets/status_stepper.dart` (Create)
*   **Type / Scope**: screen #11.
*   **Proposed Changes**:
    *   Streams the order.
    *   The stepper shows the 4 statuses. The current step grows and changes color with AnimatedContainer, and the step timestamps fade in with AnimatedOpacity.
    *   Line items, total, payment badge.
    *   This is the notification tap target.

##### 3.13 `lib/features/admin/providers/admin_provider.dart` (Create)
*   **Type / Scope**: state.
*   **Proposed Changes**:
    *   Streams orders where `paymentStatus in [none, paid]`, ordered by `createdAt desc`. This uses the `orders(paymentStatus, createdAt)` index. Delivered orders are filtered out in the app, to avoid a second inequality filter and an extra index.
    *   `advanceStatus(order)`: a Firestore update of `status`, `statusTimestamps.<code>` and `updatedAt`.
    *   `updateMeal(id, priceMillimes, available)`.
    *   Only active when `isAdmin`.

##### 3.14 `lib/features/admin/screens/admin_orders_screen.dart` (Create)
*   **Type / Scope**: screen #14.
*   **Proposed Changes**:
    *   `TabBar` (Orders / Meals).
    *   **Orders tab:** cards with customer, items and status, plus a "Move to: <next status>" button (with a confirm dialog).
    *   **Meals tab:** list of meals with price and availability. Tapping one opens `/admin/meal-edit`.

##### 3.15 `lib/features/admin/screens/admin_meal_edit_screen.dart` (Create)
*   **Type / Scope**: screen #15.
*   **Proposed Changes**: validated `Form` with the price in TND (`priceTnd` validator, converted to millimes) and an availability switch. Save shows a spinner, then a SnackBar, then pop. Disabled offline.

##### 3.16 `lib/features/cart/README.md`, `lib/features/orders/README.md`, `lib/features/admin/README.md`, `lib/features/auth/README.md`, `lib/features/settings/README.md`, `lib/features/shell/README.md`, `lib/features/profile/README.md` (Create)
*   **Type / Scope**: module docs (goal G9).
*   **Proposed Changes**: same structure as 2.9.

##### 3.17 `functions/package.json` (Create)
*   **Type / Scope**: backend manifest.
*   **Proposed Changes**:
    *   `engines.node` set to the current Cloud Functions LTS, checked in M0.
    *   Dependencies: `firebase-functions` (v2 API), `firebase-admin`, `stripe`, `@google/genai`.
    *   Dev dependencies: `@firebase/rules-unit-testing`, `firebase-functions-test`.
    *   Scripts: `serve`, `deploy`, `test` (node:test), `seed`.

##### 3.18 `functions/config.js` (Create)
*   **Type / Scope**: backend constants.
*   **Proposed Changes**: `REGION = 'europe-west1'`, `AI_REGION = 'europe-west1'`, `GEMINI_MODEL`, `AI_RATE_LIMIT = 10/hour`, `MAX_QTY = 20`, `PENDING_TIMEOUT_MIN = 30`, and `STRIPE_CURRENCY` (`'tnd'` or `'eur'`, decided in M0).

##### 3.19 `functions/index.js` (Create)
*   **Type / Scope**: exports.
*   **Proposed Changes**:
    *   `setGlobalOptions({region: REGION})`.
    *   Re-exports `placeOrder` and `onOrderWritten`, plus `createPaymentIntent`, `confirmPayment` and `aiSuggest` when their bonus exists.
    *   One line per export, so a bonus can be removed by deleting its line.

##### 3.20 `functions/src/pricing.js` (Create)
*   **Type / Scope**: pure logic.
*   **Proposed Changes**: `buildOrderLines(meals, items)` → `{lines, totalMillimes}`, or throws `{code, mealId}` for unknown, unavailable or bad-quantity items. Used by `placeOrder` and tested alone.

##### 3.21 `functions/src/placeOrder.js` (Create)
*   **Type / Scope**: callable.
*   **Proposed Changes**:
    1.  Requires auth.
    2.  Validates `address` (10–200 chars), `phone` (pattern), `paymentMethod` ("cash" or "card"), and items (1–30 lines).
    3.  Reads the meals with `getAll`, then runs `pricing.buildOrderLines`.
    4.  Writes the order: status `received`, `paymentStatus` `none` for cash or `pending` for card, `statusTimestamps.received`, `createdAt`.
    5.  Returns `{orderId, totalMillimes}`.
    6.  Errors are thrown as `HttpsError` with stable codes.

##### 3.22 `firestore.rules` (Create)
*   **Type / Scope**: security.
*   **Proposed Changes**:
    *   Implements the access table in section 7 exactly.
    *   Helpers: `signedIn()`, `isOwner(uid)`, `isAdmin()` (`get(...).data.get('role','')`), `onlyChanges(keys)` (`diff().affectedKeys().hasOnly`), and `nextStatus(from, to)`.
    *   Each block has a comment explaining it in plain words.

##### 3.23 `firestore.indexes.json` (Create)
*   **Type / Scope**: indexes.
*   **Proposed Changes**: the 3 composite indexes from section 6.

##### 3.24 `functions/test/rules.test.js` (Create)
*   **Type / Scope**: rules tests (Firestore emulator).
*   **Proposed Changes**: tests that check:
    *   a customer can't create an order, set their own role, update a meal, read another customer's order or write payments;
    *   an admin can advance a status by one step but not skip a step, and can update a meal's price but not its name;
    *   creating a user doc with `role:"admin"` is rejected.

##### 3.25 `functions/test/pricing.test.js` (Create)
*   **Type / Scope**: unit tests.
*   **Proposed Changes**: correct total for several lines, an unknown meal, an unavailable meal, quantity 0 or 21, and an empty cart.

##### 3.26 `seed/menu.json` (Create)
*   **Type / Scope**: data.
*   **Proposed Changes**:
    *   About 40 meals: 8 per category (Beef, Chicken, Seafood, Pasta, Dessert), picked from TheMealDB, with pork and alcohol dishes excluded.
    *   Each entry: `idMeal`, `name`, `nameFr`, `nameAr` (written by Claude), `category`, `thumbUrl`, `priceMillimes`.
    *   Price ranges (TND): Beef 28–38, Chicken 18–26, Seafood 30–45, Pasta 16–24, Dessert 8–14.

##### 3.27 `functions/scripts/seed.js` (Create)
*   **Type / Scope**: one-off script.
*   **Proposed Changes**:
    *   Admin SDK with Application Default Credentials (`gcloud auth application-default login`), never a key file.
    *   For each entry: create `meals/{idMeal}` if it is missing, with `available: true`. If it exists, update only name, translated names, category and thumbnail, never price or availability unless `--force` is passed.
    *   `--dry-run` prints the planned changes.

#### Step 4 — M4 notifications (owner: C app side, D server side)

##### 4.1 `lib/features/notifications/services/push_service.dart` (Create)
*   **Type / Scope**: FCM + local notifications.
*   **Proposed Changes**:
    *   A top-level `firebaseBackgroundHandler` marked `@pragma('vm:entry-point')`, which calls `Firebase.initializeApp`.
    *   `init()`:
        *   creates the `orders_channel` (high importance);
        *   initializes `flutter_local_notifications` with an `onDidReceiveNotificationResponse` callback that sends the tap to `NotificationRouter`;
        *   `requestPermission()`;
        *   `onMessage` (foreground) shows a local notification with the same data;
        *   `onMessageOpenedApp` and `getInitialMessage` go to `NotificationRouter`;
        *   `onTokenRefresh` re-saves the token.
    *   `registerToken(uid)` writes `users/{uid}/fcmTokens/{token}`.
    *   `unregister(uid)` deletes the token document, then calls `deleteToken()`.
    *   `showLocalOrderReceived(orderId)` is the fallback notification.

##### 4.2 `lib/features/notifications/notification_router.dart` (Create)
*   **Type / Scope**: tap routing.
*   **Proposed Changes**:
    *   `handle(Map data)`: if `data.type` is `order_status` or `new_order` and `orderId` is present, stores a pending `RouteSettings` (`/order-tracking`, or `/admin/orders` for admins on `new_order`).
    *   `flushPending()`: if `AuthProvider.isReady` and a user is signed in, pushes the pending route on `rootNavigatorKey` and clears it.

##### 4.3 `functions/src/notifyDecision.js` (Create)
*   **Type / Scope**: pure logic (the riskiest function, tested on its own).
*   **Proposed Changes**: `decideNotifications(before, after)` returns a list of `{audience: 'customer'|'admins', kind, status}`:
    *   created with cash → customer `received` + admins `new_order`;
    *   created with card → nothing;
    *   `paymentStatus` pending → paid → customer `received` + admins `new_order`;
    *   `status` changed → customer `<new status>`;
    *   only `notifyResult` or `updatedAt` changed → nothing;
    *   deleted → nothing.

##### 4.4 `functions/src/notifyText.js` (Create)
*   **Type / Scope**: push texts.
*   **Proposed Changes**: an FR/EN/AR table of title and body per kind/status. Falls back to FR when the locale is missing.

##### 4.5 `functions/src/onOrderWritten.js` (Create)
*   **Type / Scope**: Firestore trigger.
*   **Proposed Changes**:
    1.  `onDocumentWritten('orders/{orderId}')` calls `decideNotifications`.
    2.  For each decision it loads the tokens (the customer's subcollection, or the tokens of users where `role == 'admin'`) and calls `sendEachForMulticast`.
    3.  Each message has a notification block (title and body), all-string `data {type, orderId, status}`, and `android.notification.channelId = 'orders_channel'`.
    4.  Tokens that come back `registration-token-not-registered` are deleted.
    5.  Writes `notifyResult` ("sent n/m" or the error) on the order. `decideNotifications` ignores that field, so this doesn't re-trigger.
    6.  Logs with `orderId`.

##### 4.6 `functions/test/notifyDecision.test.js` (Create)
*   **Type / Scope**: unit tests.
*   **Proposed Changes**: one test per case in 4.3, plus "status unchanged but `updatedAt` changed → nothing" and "two fields changed at once → one customer push".

##### 4.7 `lib/features/notifications/README.md` (Create)
*   **Type / Scope**: module doc.
*   **Proposed Changes**: the three tap paths, why there are both local and FCM notifications, how to send a console test message with `data.orderId`, and why the push needs a server.

#### Step 5 — M5 ads and documentation (owners: B banner, C interstitial; all for docs)

##### 5.1 `lib/features/ads/services/ads_service.dart` (Create)
*   **Type / Scope**: ads.
*   **Proposed Changes**:
    *   Preloads an `InterstitialAd` with the test unit ID.
    *   `showInterstitialOnce(orderId)` shows it at most once per order, never while a payment is running, and reloads it after it closes.
    *   Errors are logged and ignored: an ad must never block the app.

##### 5.2 `lib/features/ads/widgets/banner_ad_widget.dart` (Create)
*   **Type / Scope**: ads.
*   **Proposed Changes**: an adaptive `BannerAd` (test ID) in a fixed-height container. Disposed with the widget. Collapses to zero height if loading fails.

##### 5.3 `lib/features/ads/README.md` (Create)
*   **Type / Scope**: module doc.
*   **Proposed Changes**: test IDs only, and why the App ID must be in the manifest.

##### 5.4 `docs/TRACEABILITY.md` (Create)
*   **Type / Scope**: requirement → code map (goal G1).
*   **Proposed Changes**: one row per requirement sub-item, with screen, file(s), owner, demo step and status. Starting content in the table below.

##### 5.5 `docs/DATA_MODEL.md` (Create)
*   **Type / Scope**: contract.
*   **Proposed Changes**: copy of sections 6–8 of this design, kept up to date as the code changes. Also the sqflite tables and the push payload `{type, orderId, status}`.

##### 5.6 `docs/DEMO_SCRIPT.md` (Create)
*   **Type / Scope**: demo plan.
*   **Proposed Changes**:
    *   Devices: phone A (customer, Android 13+), and phone B or a Google Play emulator (admin).
    *   Accounts created in advance.
    *   Steps in order: CUJ 1 → 5 → 2 → 3 → 4 (push with the app in foreground, then background, then closed) → ads → bonuses 6 → 7 → 8.
    *   Before the demo: warm the functions, check the token, keep a recorded backup video.

##### 5.7 `docs/REQUIREMENTS.md` (Modify)
*   **Type / Scope**: checklist.
*   **Proposed Changes**: tick each box as its milestone is done, with a link to `docs/TRACEABILITY.md`.

##### 5.8 `README.md` (Modify)
*   **Type / Scope**: project front page.
*   **Proposed Changes**:
    *   What the app is; screenshots added at M5.
    *   How to run, with a link to `docs/SETUP.md`.
    *   Module ownership table (section 14).
    *   Forbidden APIs on Flutter 3.16.
    *   Toolchain versions from M0.
    *   The shared debug keystore note.

##### 5.9 `test/validators_test.dart`, `test/money_test.dart`, `test/recipe_test.dart`, `test/order_status_test.dart` (Create)
*   **Type / Scope**: Flutter unit tests.
*   **Proposed Changes**:
    *   Each validator with valid and invalid input.
    *   Millimes formatting and parsing in fr/en/ar.
    *   `Recipe.fromMealDbJson`: full record, empty slots, and `meals: null`.
    *   `OrderStatus.next` and code mapping.

##### 5.10 `test/widget_test.dart` (Delete)
*   **Type / Scope**: generated counter test.
*   **Proposed Changes**: removed, because it tests the template counter app, which no longer exists.

#### Step 6 — Bonus B1: offline (owner: B)

##### 6.1 `lib/bonus/offline/cached_meal_db_api.dart` (Create)
*   **Type / Scope**: `MealDbApi` wrapper.
*   **Proposed Changes**: returns the cached row if it is younger than 7 days. Otherwise calls the network and stores the JSON. If the network fails and an older cached row exists, returns it with an `isStale` flag.

##### 6.2 `lib/bonus/offline/connectivity_service.dart`, `lib/core/widgets/offline_banner.dart` (Create)
*   **Type / Scope**: offline signal.
*   **Proposed Changes**:
    *   A `ChangeNotifier` around the `connectivity_plus` stream (API per the version resolved in M0), exposing `isOffline`.
    *   The banner animates in with AnimatedContainer.
    *   Checkout, the AI screen and the admin edit screens read `isOffline` to disable their actions.
    *   In the mandatory build, a stub always reports "online".

##### 6.3 `lib/bonus/offline/README.md` (Create)
*   **Type / Scope**: module doc + removal steps.
*   **Proposed Changes**: the offline table (section 11), how to demo it with airplane mode, and how to remove the bonus (delete the folder, flip the flag, remove `connectivity_plus` from pubspec). `sqflite` stays, because the mandatory cart uses it.

#### Step 7 — Bonus B2: AI (owner: D)

##### 7.1 `functions/src/aiSuggest.js` (Create)
*   **Type / Scope**: callable (region `AI_REGION`, secret `GEMINI_API_KEY`).
*   **Proposed Changes**:
    1.  Requires auth.
    2.  Text 1–300 characters; locale one of fr/en/ar.
    3.  Rate limit through a transaction on `aiUsage/{uid}` (10 per hour); over the limit → `resource-exhausted`.
    4.  Loads the available meals (id, name, category, price in TND).
    5.  Calls Gemini through `@google/genai` with a system prompt ("you are the waiter of this restaurant; only choose from this list; answer in <locale>"), the menu as compact JSON, and a response schema `{suggestions:[{mealId, reason}]}` with at most 3 items. Timeout 12 s.
    6.  Drops any unknown or unavailable ID.
    7.  If the call fails or the answer is empty, falls back to `keywordMatch(text, meals)`, which scores words against names, categories and a small FR/EN/AR keyword list (spicy, chicken, fish, sweet, …).
    8.  Returns `{suggestions, source}`.

##### 7.2 `functions/src/aiPrompt.js` (Create)
*   **Type / Scope**: prompt text.
*   **Proposed Changes**: the system prompt and the schema in one readable file, for the oral.

##### 7.3 `functions/test/aiSuggest.test.js` (Create)
*   **Type / Scope**: unit tests.
*   **Proposed Changes**: tests for `keywordMatch`, and the ID filter that drops unknown IDs and keeps at most 3. The Gemini call is mocked.

##### 7.4 `lib/bonus/ai/ai_service.dart`, `lib/bonus/ai/ai_assistant_screen.dart` (Create)
*   **Type / Scope**: bonus screen.
*   **Proposed Changes**:
    *   A validated text field (1–300 characters) and a send button with a spinner.
    *   Result cards appear with AnimatedOpacity. Tapping one opens `/meal`.
    *   If `source == fallback`, an info SnackBar explains.
    *   Disabled offline.
    *   Reached from the Drawer.

##### 7.5 `lib/bonus/ai/README.md` (Create)
*   **Type / Scope**: module doc.
*   **Proposed Changes**: what an LLM call is, why the key stays on the server, the prompt, the fallback, the rate limit, and how to move the function to `us-central1`.

#### Step 8 — Bonus B3: Stripe payment (owner: C app side, D server side)

##### 8.1 `functions/src/payments.js` (Create)
*   **Type / Scope**: callables (secret `STRIPE_SECRET_KEY`).
*   **Proposed Changes**:
    *   `createPaymentIntent({orderId})`:
        *   checks that the caller owns the order, the method is `card` and the payment is `pending`;
        *   amount = `totalMillimes` converted to Stripe's unit for `STRIPE_CURRENCY` (TND: rounded to a multiple of 10 millimes; EUR: a fixed test conversion rate in config, stated in the README);
        *   creates the intent with `metadata.orderId` and an `idempotencyKey` based on `orderId`;
        *   returns `{clientSecret, paymentIntentId}`.
    *   `confirmPayment({orderId})`:
        *   retrieves the intent and checks the amount and `metadata.orderId`;
        *   in one transaction, writes `payments/{piId}` and sets `paymentStatus` to `paid` or `failed`;
        *   if the order is still `pending` 30 minutes after `createdAt`, marks it `failed`.
    *   `confirmPendingPayments()` (called by the app on start): runs `confirmPayment` for each of the caller's pending orders.

##### 8.2 `functions/test/payments.test.js` (Create)
*   **Type / Scope**: unit tests with the Stripe client mocked.
*   **Proposed Changes**: wrong owner rejected; amount mismatch → failed; repeated confirm writes once; 30-minute timeout → failed.

##### 8.3 `lib/bonus/payment/stripe_gateway.dart` (Create)
*   **Type / Scope**: `PaymentGateway` implementation.
*   **Proposed Changes**:
    1.  `pay(orderId)` calls `createPaymentIntent`.
    2.  `Stripe.instance.initPaymentSheet` with the client secret and the merchant name.
    3.  `presentPaymentSheet()`.
    4.  `confirmPayment`.
    5.  Maps the outcome to `PaymentResult` paid / cancelled / failed. Cancelled leaves the order pending and shows a SnackBar with "Retry payment" on the tracking screen.

##### 8.4 `lib/bonus/payment/payment_recovery.dart` (Create)
*   **Type / Scope**: startup hook.
*   **Proposed Changes**: after `AuthProvider.isReady`, calls `confirmPendingPayments` once.

##### 8.5 `lib/bonus/payment/README.md` (Create)
*   **Type / Scope**: module doc + removal steps.
*   **Proposed Changes**:
    *   Test cards (4242…, 4000 0000 0000 9995 for decline).
    *   The payment sequence diagram.
    *   Why amounts are computed on the server.
    *   Removal steps: delete the folder, flip the flag, remove the pubspec entry and function exports. The `FlutterFragmentActivity` and AppCompat theme changes stay, because they're harmless.

### Starting traceability table (becomes `docs/TRACEABILITY.md`)

| Requirement | Where | Owner | Demo step |
|---|---|---|---|
| Cloud Firestore | `meals`, `orders`, `users`; `menu_provider`, `orders_service` | D | Show console while placing order |
| Auth email/password | `login_screen`, `sign_up_screen`, `auth_service` | A | CUJ 1 |
| Google Sign-In | `login_screen`, `auth_service.signInWithGoogle` | A | CUJ 1 |
| Forms + validators + clear errors | login, sign-up, forgot password, profile, checkout, admin meal edit, AI; `validators.dart` | A | Submit empty/invalid forms |
| Push foreground + background | `push_service`, `onOrderWritten` | C/D | CUJ 4 (3 app states) |
| Tap opens related screen | `notification_router` → `/order-tracking` | C | CUJ 4 |
| Notification from in-app action | `placeOrder` → `onOrderWritten`; local fallback | C/D | CUJ 3 |
| FR/EN/AR + switch + RTL | ARB files, `settings_screen`, `SettingsProvider` | A | CUJ 5 |
| Light/dark + persisted | `app_theme`, `SettingsProvider` | A | CUJ 5 |
| Drawer | `app_drawer` | C | Open drawer |
| BottomNavigationBar | `home_shell` | C | Switch tabs |
| TabBar | `menu_screen`, `orders_screen`, `admin_orders_screen` | B/C | Swipe categories |
| ≥10 screens | 15 screens listed in G2 | all | Walkthrough |
| Hero | `meal_card` → `meal_detail_screen` | B | CUJ 2 |
| AnimatedContainer | `status_stepper`, add-to-cart button, cart total bar | C/B | CUJ 4, CUJ 2 |
| AnimatedOpacity | `meal_card` unavailable, login fade-in, tracking timestamps | B/A/C | CUJ 2 |
| Lottie | splash, order confirmation, empty states | A/C | CUJ 1, CUJ 3 |
| State management (Provider) | `lib/**/providers/` | all | Explain in oral |
| Named routes | `routes.dart` | C | Explain |
| Arguments between screens | `route_args.dart` (`MealArgs`, `OrderArgs`) | C | CUJ 2, CUJ 4 |
| Nested navigation | `menu_tab_navigator` | C | Back button in Menu tab |
| http + FutureBuilder + ListView.builder | `meal_db_api`, `meal_detail_screen` | B | CUJ 2 |
| SnackBar / CircularProgressIndicator / empty / error | `async_view`, all screens | all | Turn off network on detail screen |
| Banner ad | `banner_ad_widget` in shell | B | Always visible |
| Interstitial ad | `ads_service.showInterstitialOnce` | C | CUJ 3 |
| Bonus: payment + transactions in Firestore | `stripe_gateway`, `payments.js`, `payments` | C/D | CUJ 8 |
| Bonus: AI | `aiSuggest.js`, `ai_assistant_screen` | D | CUJ 7 |
| Bonus: local DB offline | `core/data/app_database`, `cart_repository` (sqflite, from M3), `cached_meal_db_api` | B | CUJ 6 |

### Verification Plan

*   **Compilation/Build**: `flutter build apk --release` (with the `--dart-define` flags for enabled bonuses) succeeds at the end of every milestone, and the APK is installed and opened on the demo phone. For the backend: `firebase deploy --only functions,firestore` succeeds.
*   **Unit Tests**:
    *   `flutter test` (validators, money, recipe parsing, order status);
    *   `npm test` in `functions/` (pricing, notification decision, AI filter and fallback, payments with mocks).
*   **Rules tests**: `firebase emulators:exec --only firestore "npm --prefix functions run test:rules"`, all passing before M3 ends.
*   **Static Analysis & Linting**: `flutter analyze` reports 0 errors and 0 warnings. Search the code for the forbidden APIs (`withValues`, `WidgetStateProperty`, `onPopInvokedWithResult`): no results.
*   **Test Coverage Requirement**: no percentage target (non-goal). Every pure function listed above has at least one passing and one failing case.
*   **E2E/Integration**: `docs/DEMO_SCRIPT.md` is run in full on real devices at the end of M5, and again after each bonus. Each CUJ is marked pass or fail in the traceability table.

--------------------------------------------------------------------------------

*Drafted with EGM*
