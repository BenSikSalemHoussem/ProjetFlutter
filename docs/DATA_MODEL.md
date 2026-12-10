# Data model

What is stored where, who writes it, and the push payload. Kept in sync with
the code (`firestore.rules`, `worker/src/`, `lib/core/data/app_database.dart`).
Money is always an **int in millimes** (1 TND = 1000 millimes).

## Firestore (project `foodorder-miniprojet`)

| Collection | Document ID | Fields | Written by |
|---|---|---|---|
| `users` | uid | `email`, `displayName`, `phone`, `address` (strings), `locale` (`fr`/`en`/`ar`, used for push texts), `role` (`admin`, absent = customer), `createdAt` | the user (create, update); **never `role`** — set by `npm run make-admin` (worker, Admin SDK) |
| `users/{uid}/fcmTokens` | the FCM token | `platform`, `updatedAt` | the user (sign-in, token refresh; deleted on logout); the worker deletes dead tokens |
| `meals` | TheMealDB `idMeal` | `name`, `nameFr`, `nameAr`, `category` (`Beef`, `Chicken`, `Seafood`, `Pasta`, `Dessert`), `thumbUrl`, `priceMillimes` (int > 0), `available` (bool), `updatedAt` | `npm run seed` (worker); an admin may change only `priceMillimes`, `available`, `updatedAt` |
| `orderRequests` | auto ID | `uid`, `items` (1–30 × `{mealId, qty}`), `address`, `phone`, `note`, `paymentMethod` (`cash`), `status` (`pending` → `done`/`rejected`), `createdAt` (= server time), `clientSentAt`; set by the worker: `orderId`, `totalMillimes`, `errorCode`, `errorMealId`, `processedAt` | the customer creates (no price, no total: the rules refuse extra fields); the worker answers |
| `orders` | **same ID as the request** | `uid`, `customerName`, `items` (`{mealId, name, nameFr, nameAr, unitPriceMillimes, qty}` — snapshots), `totalMillimes`, `address`, `phone`, `note`, `paymentMethod`, `status` (`received` → `preparing` → `on_the_way` → `delivered`), `paymentStatus` (`none` for cash; `pending`/`paid`/`failed` for card, bonus B3), `statusTimestamps` (map status → time), `createdAt`, `updatedAt`, `notifiedStatuses` (statuses already pushed), `notifyResult` (last push result, debugging), `paymentIntentId` (card, B3) | the worker creates; an admin changes only `status` (one step forward), `statusTimestamps` (the new key only), `updatedAt`; the worker adds the push fields |
| `paymentRequests` | auto ID | `uid`, `orderId`, `action` (`start`/`confirm`), `status` (`pending` → `done`/`rejected`), `createdAt`; set by the worker: `clientSecret`, `amount`, `currency` (start), `paymentStatus` (confirm), `errorCode`, `processedAt` | the owner of the order creates (B3); the worker answers |
| `payments` | Stripe PaymentIntent ID | `orderId`, `uid`, `amount` (euro cents), `currency` (`eur`), `totalMillimes`, `status` (Stripe status), `result` (`paid`/`failed`), `createdAt` | the worker only (B3) |

**Read access** (`firestore.rules`, tested by `cd worker && npm run test:rules`):
`users` owner or admin · `fcmTokens` owner · `meals` any signed-in user ·
`orderRequests` owner · `paymentRequests` owner · `orders` owner or admin · `payments` owner or admin.
No client can delete anything or create an order directly.

**Indexes** (`firestore.indexes.json`): `orders(uid ↑, createdAt ↓)` for "my
orders"; `orders(paymentStatus ↑, createdAt ↓)` for the admin list (cash +
paid orders only).

### Order lifecycle

```text
app: orderRequests/{id} {status: pending}
worker (transaction): checks age (< 30 s), address/phone/note, meals exist and
  are available, quantities ≤ 20 → prices from meals → orders/{id} {received}
  → request {status: done, orderId, totalMillimes}  (or rejected + errorCode)
admin: received → preparing → on_the_way → delivered (rules: one step, admin only)
worker: each new status → push to the customer, notifiedStatuses += status
```

## Push payload (FCM)

Sent by `worker/src/notifications.js` to every token of the customer:

| Part | Content |
|---|---|
| `notification` | `title`, `body` in the customer's `locale` (FR by default), e.g. "Votre commande est en route" / "La commande n° CJGNMH a quitté le restaurant." |
| `data` (all strings) | `{type: "order_status", orderId, status, uid}` |
| `android` | `priority: high`, `channelId: orders_channel`, `tag: orderId` (one tray entry per order) |

Local notifications shown by the app (foreground pushes and the "order
received" right after checkout) use the same `data` map as a JSON payload,
id 0 and tag = orderId. Taps go to `NotificationRouter` → `/order-tracking`.

## On the phone

**sqflite** — `foodorder.db`, version 1 (`lib/core/data/app_database.dart`):

| Table | Columns | Use |
|---|---|---|
| `cart_items` | `uid`, `meal_id`, `name`, `unit_price` (millimes), `qty`; PK `(uid, meal_id)` | the cart, per user; survives restarts; cleared on logout and after an order |
| `meal_details` | `id` PK, `json`, `fetched_at` | recipe cache (bonus B1) |

**shared_preferences**: language (`fr`/`en`/`ar`) and theme (light/dark/system),
read before `runApp`.

## Outside sources

- **TheMealDB** (`https://www.themealdb.com/api/json/v1/1/lookup.php?i={id}`,
  free, no key): recipe only (ingredients, instructions, area). Names,
  prices and availability always come from Firestore.
