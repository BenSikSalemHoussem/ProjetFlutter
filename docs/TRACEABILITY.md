# Traceability: requirement → code → demo

One row per item of the teacher's spec (`docs/REQUIREMENTS.md`). "Demo" refers
to the step numbers of `docs/DEMO_SCRIPT.md`. Owners follow the design's
module split (section 14): **A** auth/settings/profile/splash/theme/l10n,
**B** menu/banner/offline, **C** shell/cart/orders/notifications/interstitial/payment,
**D** admin/worker/rules/seed/AI.

Status: ✅ done and checked on the phone · ⏳ not done yet.

## Mandatory

| Requirement | Where (files) | Owner | Demo | Status |
|---|---|---|---|---|
| Cloud Firestore | collections in `docs/DATA_MODEL.md`; `menu/services/meals_service.dart`, `orders/services/orders_service.dart`, `admin/providers/admin_provider.dart`; rules `firestore.rules` | D | 5, 6 | ✅ |
| Auth email/password | `auth/screens/login_screen.dart`, `sign_up_screen.dart`, `auth/services/auth_service.dart` | A | 1 | ✅ |
| Google Sign-In | `login_screen.dart` ("Continuer avec Google"), `AuthService.signInWithGoogle` | A | 1 | ✅ |
| Forms + validators + clear errors | `TextFormField` in login, sign-up, forgot password, profile, checkout, admin meal edit; `core/utils/validators.dart` (tested: `test/core/validators_test.dart`); messages translated via `core/l10n/messages.dart` | A | 1, 5 | ✅ |
| Push received in foreground | `notifications/services/push_service.dart` (`onMessage` → local notification) | C | 6a | ✅ |
| Push received in background / app closed | system tray (FCM `notification` block, channel `orders_channel`); sent by `worker/src/notifications.js` | C/D | 6b, 6c | ✅ |
| Tap opens the related screen | `notifications/notification_router.dart` → `/order-tracking` (3 tap paths, tested: `test/notifications/`) | C | 6a–6c | ✅ |
| Notification from an in-app action | checkout → local "Commande reçue" (`checkout_screen.dart`) + worker push for the new order | C/D | 5 | ✅ |
| FR / EN / AR + in-app switch | `core/l10n/app_{fr,en,ar}.arb`, `settings/screens/settings_screen.dart`, `SettingsProvider` | A | 2 | ✅ |
| Correct RTL in Arabic | `MaterialApp` locale `ar` → RTL; `EdgeInsetsDirectional`; recipe quantities forced LTR | A | 2 | ✅ |
| Light/dark toggle, persisted | `core/theme/app_theme.dart`, `SettingsProvider` (shared_preferences, read before `runApp`) | A | 2 | ✅ |
| Drawer | `shell/widgets/app_drawer.dart` | C | 2, 6 | ✅ |
| BottomNavigationBar | `shell/screens/home_shell.dart` (4 tabs, cart badge) | C | 3, 4 | ✅ |
| TabBar | `menu/screens/menu_screen.dart` (categories), `orders/screens/orders_screen.dart` (active/past), `admin/screens/admin_orders_screen.dart` (orders/meals) | B/C/D | 3, 7, 6 | ✅ |
| ≥ 10 distinct screens | 17 (with the AI assistant): splash, login, sign-up, forgot password, menu, meal detail, cart, checkout, order confirmation, orders, order tracking, profile, settings, admin orders, admin meal edit, home shell | all | whole demo | ✅ |
| Hero | `menu/widgets/meal_card.dart` → `meal_detail_screen.dart` (photo) | B | 3 | ✅ |
| AnimatedContainer | add-to-cart button (`meal_detail_screen.dart`), cart total bar (`cart_screen.dart`), status stepper (`orders/widgets/status_stepper.dart`), settings | B/C/A | 3, 4, 6 | ✅ |
| AnimatedOpacity | unavailable meal (`meal_card.dart`), login fade-in (`login_screen.dart`), stepper timestamps | B/A/C | 1, 3, 6 | ✅ |
| Lottie | splash (`splash_screen.dart`), order confirmation (`assets/lottie/success.json`), empty states (`core/widgets/async_view.dart`, `empty.json`) | A/C | 1, 4, 5 | ✅ |
| State management (Provider) | `main.dart` (MultiProvider + `ChangeNotifierProxyProvider` per user); `**/providers/*.dart` | all | oral | ✅ |
| Named routes | `app/routes.dart` (`Routes.*`, `onGenerateRoute`) | C | oral | ✅ |
| Arguments between screens | `app/route_args.dart` (`MealArgs`, `OrderArgs`, typed) | C | 3, 6 | ✅ |
| Nested navigation | `shell/widgets/menu_tab_navigator.dart` (Navigator inside the Menu tab, own `HeroController`) | C | 3 | ✅ |
| `http` + `FutureBuilder` + `ListView.builder` | `menu/services/meal_db_api.dart` (TheMealDB), `meal_detail_screen.dart` (FutureBuilder + ingredients `ListView.builder`); lists in menu, cart, orders, admin | B | 3 | ✅ |
| SnackBar | `core/widgets/snack.dart`; add to cart, swipe-delete + Undo (`cart_screen.dart`), errors | all | 3, 4 | ✅ |
| CircularProgressIndicator | `core/widgets/async_view.dart`, every form button while sending | all | 1, 5 | ✅ |
| Empty and error states (+ retry) | `AsyncView` (Lottie empty, error + Retry), offline checkout guard | all | 3, 4 | ✅ |
| Banner ad (test ID) | `ads/widgets/banner_ad_widget.dart`, under the shell tabs | B | 3 | ✅ |
| Interstitial ad (test ID) | `ads/services/ads_service.dart`, when leaving the confirmation, once per order | C | 5 | ✅ |

## Bonus

| Bonus | Where | Owner | Demo | Status |
|---|---|---|---|---|
| Local database (sqflite) for offline use (B1) | cart `cart/services/cart_repository.dart`; recipe cache `bonus/offline/cached_meal_db_api.dart` (table `meal_details`, 7 days); offline strip `core/widgets/offline_banner.dart`; see `lib/bonus/offline/README.md` | B | 4, 8 | ✅ |
| AI feature (B2) | Gemini meal suggestions: `bonus/ai/ai_assistant_screen.dart`, `ai_service.dart`; `ai_prompt.dart`, `keyword_match.dart` (fallback); Gemini called directly by the app; see `lib/bonus/ai/README.md` | D | 8 | ✅ |
| Online payment (Stripe test) + transactions in Firestore (B3) | `bonus/payment/stripe_gateway.dart` (payment sheet), `pay_now_button.dart`; worker `src/payments.js`, `paymentRules.js`, `stripe.js`; `payments` collection; see `lib/bonus/payment/README.md` | C/D | 4, 9 | ✅ |

## Tests

| Command | What |
|---|---|
| `flutter test` | validators, money (fr/en/ar), cuisine names, recipe parsing, recipe cache (B1), meal model, cart provider, order status, notification router AI filter/fallback/Gemini call mocked (49 tests) |
| `cd worker && npm test` | order pricing/validation, push decision and texts, payment amount/owner/outcome (23 tests) |
| `cd worker && npm run test:rules` | Firestore rules on the emulator (30 tests) |
