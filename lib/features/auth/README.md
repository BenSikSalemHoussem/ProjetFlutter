# Auth module (M1, student A)

Splash, sign-in (email/password or Google), sign-up, forgot password, and
the `users/{uid}` profile document behind every signed-in screen.

## How it works

```text
app start ──► SplashScreen ("/")  waits 1.5 s AND auth.isReady
                 │
                 ├─ signed in  ──► /home  (shell)
                 └─ signed out ──► /login ──► /signup, /forgot-password

FirebaseAuth.authStateChanges() ──► AuthProvider._onAuthChanged(user)
   user == null : _user = null
   user != null : loadOrCreateProfile  (users/{uid}, created if missing)
                  locale differs?  ──► save settings language in users/{uid}.locale
                  PushService.registerToken(uid)   (not awaited)
   then isReady = true, notifyListeners()
```

- **One listener decides who is signed in.** The screens only call
  `signIn`, `signUp`, `signInWithGoogle`, `sendPasswordReset`; the
  `authStateChanges` listener loads the profile. That way a session restored
  at start-up, an email sign-in and a Google sign-in all go through the same
  code (`providers/auth_provider.dart`).
- **`isReady` waits for the role.** It becomes true only after the profile
  (and so `role`) is loaded. The splash waits for it, so on a cold start the
  shell opens with the right role. After the login screen the shell opens
  at once and the Admin entry appears when the profile arrives.
- **The profile is created by the app, without `role`.** On first sign-in
  (Google, or a sign-up cut in the middle) `loadOrCreateProfile` writes
  `email`, `displayName`, `locale`, `createdAt` (`services/auth_service.dart`).
  `AppUser.toFirestore()` never contains `role`, and the rules refuse it
  anyway (`firestore.rules`, block `users`: create only if `role` is absent,
  update only if `role` is not touched). Admins are made on the laptop with
  `cd worker && npm run make-admin -- <email>` (Admin SDK).
- **If the profile cannot be loaded** (no network), the user is still let in
  with a minimal `AppUser` built from Firebase Auth, as a customer.
- **FCM token:** saved under `users/{uid}/fcmTokens/{token}` on sign-in;
  on logout `signOut` first deletes it (and the token itself) while still
  signed in, because the rules only let the owner delete it
  (`providers/auth_provider.dart`, `../notifications/services/push_service.dart`).
- **Errors are never shown raw.** `runGuarded` (`core/state/async_state.dart`)
  catches the exception, `messageForError` (`core/utils/firebase_error_messages.dart`)
  turns the Firebase code into a `Msg` (for example `invalid-credential` →
  `Msg.invalidCredential`, `email-already-in-use` → `Msg.emailInUse`), and the
  screen shows it translated in a SnackBar (`core/widgets/snack.dart`).
- **Google picker closed** is not an error: `signInWithGoogle` returns
  `null` and the login screen does nothing.
- Google sign-in needs the team's debug SHA-1 registered in Firebase
  (`docs/SETUP.md`).

## Files

| File | Role |
|---|---|
| `models/app_user.dart` | `AppUser` (uid, email, displayName, phone, address, locale, `isAdmin` = `role == "admin"`), `toFirestore` without `role` |
| `services/auth_service.dart` | Firebase Auth calls (email, Google, reset, sign-out) + read/create/update `users/{uid}` |
| `providers/auth_provider.dart` | `user`, `isAdmin`, `isReady`, actions returning `true`/`false` + `error`, locale sync, FCM token |
| `screens/splash_screen.dart` | Screen 1: Lottie (`assets/lottie/splash.json`), waits 1.5 s and `isReady` |
| `screens/login_screen.dart` | Screen 2: email + password, Google button, form fades in (`AnimatedOpacity`) |
| `screens/sign_up_screen.dart` | Screen 3: name, email, password, confirmation, all validated |
| `screens/forgot_password_screen.dart` | Screen 4: sends the Firebase reset e-mail, `AnimatedSwitcher` to a "link sent" view |

## Requirements covered

- **Firebase Auth, email + Google**: `services/auth_service.dart`, `:26`, `:44`.
- **Validated forms**: `Validators.email`, `required`, `password` (8+ chars,
  a letter and a digit), `confirmPassword` (`core/utils/validators.dart`,
  tested in `test/core/validators_test.dart`).
- **Provider**: `AuthProvider` created in `lib/main.dart`; the menu,
  cart, orders and admin providers follow its uid (`ChangeNotifierProxyProvider`).
- **Lottie**: `screens/splash_screen.dart`.
- **Implicit animation**: `screens/login_screen.dart`.

## Likely questions

- **Why can a customer not make themself admin?** The app never sends
  `role`, and even a modified app would be refused by the rules. Only the
  worker (Admin SDK, bypasses rules) writes it.
- **Why delete the token before `signOut`?** After sign-out the rules see
  no user, so the delete would be refused, and the phone would keep getting
  the previous user's pushes.
- **Why does the splash wait at least 1.5 s?** So the animation is seen
  even when the session is restored instantly.

## Test it by hand

1. Fresh install: the splash plays, then the login screen.
2. Sign up with a bad e-mail, a short password, a different confirmation:
   each field shows its error in the current language.
3. Sign up correctly: you land on the Menu tab. In the Firebase console,
   `users/{uid}` has no `role` and `fcmTokens` has one document.
4. Logout (Drawer), then sign in with a wrong password: SnackBar "Wrong
   email or password". Sign in with the customer account from `ACCOUNTS.md`.
5. "Continue with Google", then close the picker: nothing happens.
6. Kill and reopen the app: the splash goes straight to `/home`.
7. Sign in as the admin (`ACCOUNTS.md`): the Drawer shows *Admin*.
