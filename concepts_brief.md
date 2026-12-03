# Food Ordering App (Flutter mini-project)

* **Author:** HOUSSEM
* **Date:** 2026-12-02

## Overview

An Android app for **one restaurant**. Customers browse a menu of about 40 meals, put them in a cart, place an order, follow its status and get push notifications when the status changes. An **admin** account changes order statuses and edits meal prices and availability.

The app is an academic mini-project. Its purpose is to show every mandatory requirement in `docs/REQUIREMENTS.md`, plus the three bonuses (online payment, AI, offline database), in a live demo. Each of the 3–4 students must be able to explain the part they present.

Technology:
- Flutter 3.16.2 / Dart 3.2.2. This version is fixed, which limits which package versions can be used.
- Provider for app state and `http` for REST calls, following the teacher's TP corrections.
- Firebase: Auth, Firestore, Cloud Messaging.
- One small Cloud Functions backend on the Blaze plan.

The backend exists because three things must never ship inside the app: the key that sends push notifications, the Stripe secret key and the Gemini API key. Sending a push needs a server anyway, so the same backend also computes order totals, creates payments and runs the AI assistant.

## Analysis

Seven reviewers looked at the concept. All of them think it can be built. None of them think it is ready to code yet. The biggest risks are not the features themselves. They are:

1. **The tool versions on Flutter 3.16.2.** Pub already refuses packages that need a newer Dart, so the real danger is in the Android build. A 3.16 project starts on old versions of the Android build tools (Gradle, the Android Gradle Plugin, Kotlin). Current Android Studio ships Java 21, which those old tools cannot run. Stripe, Firebase, ads and local notifications each need a newer Android SDK level and Kotlin. `flutter_localizations` on 3.16 locks `intl` to exactly 0.18.1. Some generated code will also use Flutter APIs that 3.16 doesn't have yet.
   - **Answer:** start with a one-day "dependency spike". Create an empty app, add every planned package (bonuses included), switch Gradle to Java 17, set minSdk and compileSdk, build a release APK, run it on a phone and open the Stripe payment sheet once. Commit the lock file and pin the exact versions that worked. No feature code before this passes.

2. **The order and payment flow was undefined, and five parts of the app depend on it.** Those parts are cart, checkout, notifications, admin and payment. If the app writes orders with its own total, anyone can change the price, and Firestore security rules cannot check a total across several items.
   - **Answer:** clients never write orders. A single server function, `placeOrder`, reads the real prices and writes the order, keeping a copy of each item's name and price. Orders have two separate fields:
     - `status`: received → preparing → on the way → delivered
     - `paymentStatus`: none, pending, paid, failed

     **Cash on delivery** is the default checkout, so ordering works even with no payment bonus. Stripe is added later as a second payment method behind a small `PaymentGateway` interface. Offline checkout fails clearly instead of being queued and sent later.

3. **A mandatory requirement (the "order confirmed" push) depends on optional infrastructure.** That infrastructure is the Blaze billing plan, a successful function deploy and a stored device token. Google Cloud billing can reject Tunisian cards.
   - **Answer:** on day 0, turn on Blaze, set a $1–5 budget alert and deploy a hello-world function. As a backup, the app always shows a local notification as soon as an order is placed. Background notifications and tap-to-open can also be demonstrated with test messages sent from the Firebase console.

4. **External accounts can fail late.**
   - Stripe needs a supported business country to sign up, and reviewers disagree on whether it accepts Tunisian dinar (TND).
   - Google Sign-In fails with "error 10" until every development machine's SHA-1 fingerprint is registered.
   - A Gemini key created in the billed project may count as paid usage.
   - **Answer:** check all three on day 0. Fall back to EUR in Stripe test mode, or to Konnect sandbox. Use a shared debug keystore. Create the Gemini key in a separate project with no billing.

**Contradictions in the concept and how they are resolved:**
- **Two sources of menu data.** Firestore owns everything about selling: name, category, picture, price, availability and translated names. TheMealDB only supplies recipe content (ingredients, instructions) on the meal detail screen. The meal ID (`idMeal`) links the two. That detail screen is the clearly labelled `http` + `FutureBuilder` + `ListView.builder` example.
- **Two offline caches.** Firestore's built-in cache keeps server data (meals, orders). sqflite keeps what Firestore can't: the cart, which belongs to the phone, and the TheMealDB recipe responses. The meal list is never copied into sqflite.
- **One builder vs student authorship.** Claude builds the project in separate modules with written contracts and a README per module. Each student then makes and runs one small change in their own module before the oral, so they can answer "show me where this happens".
- **Every bonus vs an unknown deadline.** Every risky integration (push, payment, AI) is tested once in week 1. A git tag freezes a working "mandatory-only" version before any bonus starts, and each bonus can be removed by following written steps.

**Ideal result:** a phone demo in which every requirement checkbox has a named screen, file and demo step. Nothing secret is in the app. Any one bonus can fail or be removed without breaking the mandatory part.

## Goals vs. Non-Goals

* **In-Scope Goals:**
  * Every mandatory requirement in `docs/REQUIREMENTS.md`, demonstrated on a real Android phone (Android 13+).
  * **Screens (15 without bonuses):** splash (Lottie), login, sign-up, forgot password, menu with a category TabBar, meal detail (Hero + REST), cart, checkout (validated form), order confirmation (Lottie), orders (TabBar: active / past), order tracking (AnimatedContainer steps), profile edit, settings, admin orders, admin meal edit.
  * **Navigation:**
    * A root `MaterialApp` with named routes and a global `navigatorKey`.
    * A home shell with Drawer + BottomNavigationBar (Menu / Cart / Orders / Profile).
    * **One nested Navigator**, in the Menu tab (menu → meal detail), with its own `HeroController` so Hero still works.
    * Notification taps always open root routes, and only after login and role are loaded.
  * **Firestore:** collections `users`, `users/{uid}/fcmTokens`, `meals`, `orders`, `payments`. Security rules are written as a commented access table and tested in the emulator. Indexes are committed.
  * **Admin:** a `role: "admin"` field set by hand in the Firebase console. The rules block anyone from setting `role` on themselves. New-order pushes reach admins by looking up the device tokens of admin users (no FCM topic, because any app could subscribe to one).
  * **Money:** whole numbers in millimes (`priceMillimes`), never decimals. One server-side function computes every total.
  * **Notifications:**
    * Foreground display through `flutter_local_notifications`.
    * The Android 13 permission prompt.
    * A background message handler.
    * All three tap paths (app closed, in background, in foreground) go through one routing function.
    * Device tokens are removed on logout, so switching between the customer and admin accounts on one phone works.
    * The language of push text follows the user's app language.
  * **Settings:** language (FR/EN/AR with RTL) and theme stored in `shared_preferences` and loaded before the app starts, so nothing flashes at startup.
  * **Ads:** Google test IDs only. The banner sits in the shell. The interstitial shows after the order confirmation is closed, never during payment.
  * **Bonuses:**
    * Offline: sqflite holds the cart and the recipe cache.
    * AI: a "meal assistant" through Gemini that returns at most 3 meal IDs from the real menu, with reasons in the user's language and a keyword fallback.
    * Payment: Stripe test PaymentSheet. The server checks the payment and writes `payments/{paymentIntentId}`, which also prevents duplicates.
  * Seed script for the ~40 meals. Safe to re-run: it never overwrites the admin's price edits. Pork and alcohol recipes are removed.
* **Out-of-Scope Non-Goals:**
  * iOS, web and desktop.
  * Several restaurants, delivery drivers, live delivery tracking.
  * Customers cancelling orders, refunds, promo codes, delivery fees.
  * Admin creating new meals (only price and availability are editable).
  * Translating full recipe text: meal names get FR/AR versions; ingredients and instructions stay in English, which will be said in the oral.
  * A Stripe webhook: the server checks the payment directly after it succeeds, and again on app start.
  * Advanced architecture the course doesn't cover: no go_router, code generation, Bloc/Riverpod or dependency-injection frameworks.

## Alternatives Weighed

* **TheMealDB as the menu, with one price per category (zoom-out reviewer):** rejected by author. It removes the seed script and the meal edit screen, but it loses per-meal prices and availability, and the validated admin form that counts toward the forms requirement.
* **The app writes orders with its own total:** rejected. Anyone could change prices, and security rules cannot check a total across several items.
* **One combined status for order and payment:** rejected. It ties the core order flow to the payment bonus. Separate `status` and `paymentStatus` let Stripe be dropped without touching the core flow.
* **Creating the order only after payment succeeds:** rejected. It makes cash on delivery a different path, and an app killed mid-payment loses the order.
* **An FCM topic for admin notifications:** rejected. Any app installation can subscribe to a topic and receive every order.
* **Sending pushes directly from the app:** rejected. The app would have to contain a Google service-account key.
* **Local notification only, with no Cloud Function:** rejected as the main path, because it doesn't use `firebase_messaging`. It is kept as a backup alongside the server push.
* **Claude API for the AI feature:** rejected by author on cost. It has no free tier, while Gemini has one.
* **On-device ML Kit for the AI feature:** rejected. Weaker demo and more native setup on Flutter 3.16.
* **Hive for the offline bonus:** rejected in favour of sqflite, which the course already uses.
* **Copying the meal list into sqflite:** rejected. It duplicates Firestore's own offline cache, and the two copies can disagree.
* **TypeScript for Cloud Functions:** rejected by author. Plain JavaScript has no build step and is easier for students to explain.
* **A nested Navigator in every tab:** rejected. One (in the Menu tab) meets the requirement with less complexity.
* **Upgrading Flutter:** rejected by author. The project stays on 3.16.2, and the dependency spike covers the risk.

## Key Decisions & Staging for Next Steps

**Decisions (choices delegated to Claude by the author):**
1. Firestore `meals` collection seeded from TheMealDB, with per-meal prices, availability and `nameFr`/`nameAr`. Recipe details come live from TheMealDB on the detail screen, cached in sqflite.
2. Two admin screens: order status and meal edit. Admin identity is the `role` field plus security rules. Admin pushes go to the device tokens of admin users.
3. Orders are created only by `placeOrder` (server). Separate `status` and `paymentStatus` fields. Cash on delivery by default, Stripe as an optional second method. No webhook: `confirmPayment` checks with Stripe and is re-run on app start for unpaid orders.
4. Backend: plain JavaScript, Firebase Functions v2, current Node runtime, one region in one constant on each side (Dart and Functions).
5. Bonus order by risk: **offline → AI → Stripe**. The cart uses sqflite from day 1, which makes the offline bonus mostly free.
6. Folder layout: `lib/core/` (theme, l10n, routing, shared widgets, async-state helper) and `lib/features/<feature>/{models,services,providers,screens}`, using the same names as the teacher's TPs. Bonuses live in their own folders and are wired in from one file, `lib/app/app_modules.dart`.
7. Provider: Cart, Orders and Admin providers depend on the logged-in user and reset on logout. Each follows the course pattern (`isLoading`, `errorMessage`), with one shared widget for loading, error and empty states.
8. Suggested team split, for the oral:
   - **A:** auth, profile, settings, theme, languages/RTL, splash.
   - **B:** menu, REST, animations, offline, banner ad.
   - **C:** cart, checkout, orders, notification routing, interstitial ad, payment.
   - **D:** admin screens, Cloud Functions, rules, seed script, AI.

**Day 0, before any feature code:**
- Pick the applicationId, the Firestore location and the Functions region. All are permanent.
- Run the dependency spike (see Analysis point 1).
- Turn on Blaze with a budget alert, and deploy a hello-world function.
- Create a Stripe test account and a test PaymentIntent in TND. If either fails, use EUR, or Konnect.
- Create a Gemini key in a separate project with no billing.
- Set up a shared debug keystore and register its SHA-1/SHA-256.

**Milestones (each ends with an APK you can demo):**
- **M0:** dependency spike and account checks.
- **M1:** auth, theme, languages, shell and navigation.
- **M2:** menu, REST, animations.
- **M3:** cart, `placeOrder` (cash), orders, admin, rules.
- **M4:** push notifications end to end.
- **M5:** ads, then the "mandatory-only" git tag.
- **Bonuses:** offline, then AI, then Stripe.

**Questions only the team can answer (ask the teacher):**
- The presentation date.
- Whether a local notification counts as "triggered by an in-app action".
- How individual authorship is checked in the oral.

**Facts to check during M0 (reviewers stated them from memory):** exact package versions; the `intl` pin in 3.16; the Android build requirements of flutter_stripe 10.x; whether google_sign_in 6.x still works; Stripe TND support; current Node runtimes on Cloud Functions; Gemini free-tier models, quotas and region rules.

**Docs to write during `/egm-draft`:**
- `docs/DATA_MODEL.md`: collections, fields, status codes, sqflite tables, push payloads, function inputs and outputs.
- A table mapping each requirement to its screen, file, owner and demo step.
- One sequence diagram per flow: order → push; payment; AI.
- A demo script.
