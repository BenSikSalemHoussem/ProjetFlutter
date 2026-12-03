# Admin module (M3, student D)

Shown only to users whose `users/{uid}.role` is `"admin"` (Drawer entry).
The role is set with the worker (`npm run make-admin -- <email>`); the app
can never set it (rules).

## Files

| File | Role |
|---|---|
| `providers/admin_provider.dart` | Live open orders (cash + paid), `advanceStatus`, `updateMeal`; active only for admins |
| `screens/admin_orders_screen.dart` | Screen #14: TabBar Orders / Meals; "Move to: <next status>" with a confirm dialog |
| `screens/admin_meal_edit_screen.dart` | Screen #15: price in TND (validated, saved in millimes) and availability switch |

## Requirements covered

- **Roles / security**: `firestore.rules` (`isAdmin()`, `nextStatus()`, `onlyChanges()`), tested in `worker/test/rules.test.js` (26 tests).
- **Firestore query + index**: `providers/admin_provider.dart:53` uses `orders(paymentStatus, createdAt desc)` from `firestore.indexes.json`.
- **Firestore updates**: `providers/admin_provider.dart:84` (status + `statusTimestamps.<code>`), `:96` (meal).
- **Validated form**: `screens/admin_meal_edit_screen.dart:92`, converted with `parseTndToMillimes` (`:50`).
- **Dialog**: `screens/admin_orders_screen.dart:69`.

## Likely questions

- **Can a customer call `advanceStatus` by hacking the app?** The call
  reaches Firestore, which refuses it: only an admin may update an order,
  only `status` / `statusTimestamps` / `updatedAt`, and only one step forward.
- **Why are delivered orders filtered in the app?** Filtering them in the
  query would need a second inequality filter and another index.
- **Why can the admin not rename a meal?** Names, category and picture come
  from the seed (`seed/menu.json`); the rules allow only price and availability.
