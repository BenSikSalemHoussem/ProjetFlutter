# Notifications module (M4, student C; worker side: student D)

Order status pushes (FCM) and what happens when the customer taps one.

## Who sends what

```text
admin moves the order          Firestore                 Laptop worker (npm start)
(or worker creates it) ──► orders/{id}.status ───────► orders listener
                                                        decideNotification(order)
                                                        texts in users/{uid}.locale
                         users/{uid}/fcmTokens/* ◄──── sendEachForMulticast
                                                        notifiedStatuses += status
phone tray: "Votre commande est en route" (tag = orderId)
```

- **Why a server?** A phone cannot push to another phone: sending needs the
  Firebase service-account key, which must never be in the APK. On the free
  Spark plan there are no Cloud Functions, so the laptop worker sends
  (`worker/src/notifications.js`).
- **No double push after a worker restart:** the worker sees every order again
  when it starts. It writes the statuses already pushed in
  `notifiedStatuses`, and skips changes older than 10 minutes
  (`worker/src/notifyDecision.js`, tested in `worker/test/notify.test.js`).
- **Language:** the customer's app saves its language in `users/{uid}.locale`;
  the worker picks the FR/EN/AR text (`worker/src/notifyText.js`), FR by default.
- **Dead tokens** (app uninstalled) are deleted when FCM reports them.
- **No push for card orders until they are paid**, and no admin push
  (the admin screen updates live instead).

## Local notification vs FCM push

Right after checkout the app shows a local "Commande reçue" itself, so the
customer gets it even if the worker or FCM is slow. A few seconds later the
worker's "received" push arrives. Both use Android tag = orderId and id 0,
so the push **replaces** the local one: one tray entry per order, and each
new status replaces the previous one (`onlyAlertOnce`: no second sound).

## The three tap paths, one owner

| App state when tapped | Who receives the tap | Goes to |
|---|---|---|
| Closed (killed) | `getInitialMessage()` / `getNotificationAppLaunchDetails()` in `PushService.init` | `NotificationRouter.handle` |
| Background | `FirebaseMessaging.onMessageOpenedApp` | `NotificationRouter.handle` |
| Foreground | FCM does not display anything; `onMessage` shows a local notification with the same data as JSON payload; its tap → `onDidReceiveNotificationResponse` | `NotificationRouter.handle` |

`NotificationRouter` (`notification_router.dart`) is the only code that opens
a screen from a notification. It keeps the tap as *pending* until the home
shell is on screen **for the same user** the push was sent to, then pushes
`/order-tracking` on the root navigator.

- Cold start: the splash replaces itself with `/home`; pushing before that
  would be replaced too. So the shell (not the splash) flushes.
- Fresh sign-in: the profile loads after the shell is built, so the shell
  follows the uid in `build()` and re-attaches when it arrives.
- Push for another account (phone changed user): dropped, the rules would
  refuse to show that order anyway.
- Logout deletes the token document **and** the token itself
  (`removeToken` → `deleteToken`), so the next user of the phone never gets
  the previous user's pushes.

## Files

| File | Role |
|---|---|
| `services/push_service.dart` | channel `orders_channel`, background handler, token register/remove, foreground display, the 3 tap paths, `showLocalOrderReceived` |
| `notification_router.dart` | single owner of notification navigation |
| `../shell/screens/home_shell.dart` | `attachShell` / `detachShell` |
| `../orders/screens/checkout_screen.dart` | local "order received" after a successful checkout |
| `worker/src/notifications.js`, `notifyDecision.js`, `notifyText.js` | server side |

## Test it by hand

1. `cd worker && npm start` (prints `order … received: sent 1/1`).
2. Sign in as the customer (see `ACCOUNTS.md`) and place an order.
3. On a second phone (or the same one, after logout/login) sign in as the
   admin and move the order to *En préparation*.
4. Try the three states: app open, app in background (Home), app killed
   (`adb shell am kill tn.miniprojet.foodorder` after Home). The tap must open
   the order's tracking screen each time.

Firebase console test message: *Messaging → New campaign → Notifications*,
channel `orders_channel`, custom data `type=order_status`, `orderId=<id>`,
`uid=<customer uid>`.

Tests: `test/notifications/notification_router_test.dart` (wait for the shell,
same user only, uid arriving late, old shell detaching).
