# Demo script (about 12 minutes)

Each step names what to show and the requirement it proves (see
`docs/TRACEABILITY.md`). Test accounts and passwords: `ACCOUNTS.md`.

## Before the demo (the day before, then 15 minutes before)

- [ ] **Laptop**: `cd worker && npm start` → prints `Listening to orderRequests and orders`. Keep it running (no worker = no orders, no pushes). Laptop and phones on a working internet connection.
- [ ] **Phone A (customer)**: latest APK (`flutter build apk --release`, then `adb install -r build/app/outputs/flutter-apk/app-release.apk`), signed in as the **customer**, notifications allowed, **ad-blocking DNS / Private DNS off** (otherwise ads never load), French, light theme, cart empty.
- [ ] **Device B (admin)**: second phone or the emulator (Google Play image), signed in as the **admin**.
- [ ] Clear old notifications on phone A. Check that a test order works end to end once (then delete nothing: past orders are fine in the "Past" tab).
- [ ] Record a **backup video** of steps 3–6 in case the network fails during the oral.
- [ ] Optional: Firebase console open on the laptop (Firestore → `orders`) to show documents appear.

## Steps

**1. Start, sign-in, forms** (Lottie, auth, forms, AnimatedOpacity)
- Kill and open the app on phone A: Lottie splash → home (already signed in). Open the drawer → *Se déconnecter*.
- Login screen (fades in). Tap *Se connecter* with empty fields → red messages; type a bad e-mail → "e-mail invalide". Sign in with the customer account (spinner in the button).
- Show the *Continuer avec Google* button (Google Sign-In is wired; use it if a Google account is on the phone). Mention *Mot de passe oublié* and *Créer un compte* screens.

**2. Language, RTL, theme** (multilingual, RTL, theme persisted, Drawer)
- Drawer → *Paramètres*: switch to **العربية** → the whole UI mirrors (RTL). Switch to **English**, then back to **Français**.
- Toggle dark theme. Kill the app and reopen: the theme and language are kept.

**3. Menu and meal detail** (TabBar, Hero, http + FutureBuilder + ListView.builder, nested navigation, banner)
- Swipe the category tabs (Bœuf, Poulet, Fruits de mer…). Point at the **test banner** under the list.
- Tap a meal: the photo flies (**Hero**), the recipe loads from TheMealDB (**http + FutureBuilder**, spinner), ingredients are a **ListView.builder**. Cuisine is shown in French.
- Change the quantity, tap *Ajouter* → the button animates (**AnimatedContainer**), SnackBar.
- Switch to the *Panier* tab and back: the Menu tab is still on the detail page (**nested Navigator**). Android Back returns to the list.
- Error state: airplane mode → open another meal → error + *Réessayer*; airplane mode off → Retry works.

**4. Cart** (BottomNavigationBar badge, SnackBar + Undo, AnimatedContainer, Lottie empty, sqflite)
- Badge on the cart tab. Swipe a line away → SnackBar *Annuler* brings it back. Total bar animates.
- Kill the app, reopen: the cart is still there (**sqflite**). Empty cart → Lottie empty state.

**5. Checkout and order** (forms, Firestore, notification from an in-app action, interstitial)
- Checkout with an empty phone → validation message; fill it (prefilled from the profile after the first order).
- *Commander*: "Envoi au restaurant…" → the laptop worker prints `order … created` → confirmation screen (Lottie) with the order number and the total **computed by the server**.
- The "**Commande reçue**" notification appears (in-app action). Optional: show the new document in the Firestore console.
- Tap *Retour au menu* → **interstitial test ad** → close it → back on the Menu tab.

**6. Admin and push notifications in 3 app states** (push foreground/background/closed, tap opens the screen, TabBar, AnimatedContainer)
- Device B: drawer → *Administration* → *Commandes* tab: the new order is at the top.
- **a. Foreground**: phone A open on the menu. Device B: *Passer à : En préparation* → confirm. Phone A: notification "Votre commande est en préparation" → tap it → **order tracking** screen; the stepper animates.
- **b. Background**: phone A → Home button. Device B: *Passer à : En route*. Phone A: tap the notification → app comes back on the tracking screen.
- **c. Closed**: phone A → recent apps → swipe the app away. Device B: *Passer à : Livrée*. Phone A: tap the notification → the app starts (splash) and opens the tracking screen.
- Device B, *Plats* tab: change a price or mark a meal unavailable → phone A's menu updates live (unavailable meal greyed out, **AnimatedOpacity**); undo it.

**7. Orders tab and profile**
- *Commandes* tab: **TabBar** *En cours* / *Passées*, tap an order → tracking.
- *Profil* tab: name, phone, address (validated form).

**8. Bonuses**
- **Offline (B1)**: open two meals online. Airplane mode on → red strip *Hors ligne* at the bottom; menu and photos still shown; an already-opened meal shows its recipe (sqflite cache); a new one shows *Pas de connexion Internet* + *Réessayer*. Airplane mode off → strip disappears, *Réessayer* works.
- **AI (B2)**: Drawer → *Assistant IA* → chip *Quelque chose d'épicé avec du poulet* → *Proposer des plats*: 1–3 chicken dishes with a reason in French. Tap a card → meal page. Explain: the app sends the menu read from Firestore + the question to Gemini, keeps only real dish ids, keyword fallback if Gemini is down.
- **Card payment (B3)**: cart → *Commander* → **Carte bancaire (test Stripe)** → the Stripe sheet shows TEST MODE and the amount in € → card `4242 4242 4242 4242`, 12/34, 123 → "Paiement accepté", order "Payée", push "Commande reçue" (laptop log `payment confirm …: paid`). Explain: secret key on the laptop, amount from the stored total, checked with Stripe, `payments` document. Optional: Stripe test dashboard → Payments.

## If something goes wrong

| Symptom | Fix |
|---|---|
| "Le serveur ne répond pas" on checkout | the worker is not running → `cd worker && npm start`, retry |
| No banner / no interstitial | ad-blocking DNS on the phone, or no network; ads never block the app — show the code and the backup video |
| No push | worker log shows `no device` → sign out and in again on phone A (re-registers the token); check notifications are allowed |
| Order refused "expired" | the phone was offline when it sent the order; retry with network |
