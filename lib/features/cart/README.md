# Cart module (M3, student C)

The cart of the signed-in user. It lives only on the phone, in **sqflite**,
so it survives an app restart. Nothing about the cart is sent to Firestore
until checkout.

## Files

| File | Role |
|---|---|
| `models/cart_item.dart` | `CartItem(mealId, name, unitPriceMillimes, qty)`, `lineTotal`, row mapping |
| `services/cart_repository.dart` | `abstract CartRepository` + `SqfliteCartRepository` (load / save in a transaction / clear) |
| `../../core/data/app_database.dart` | Opens `foodorder.db` v1: tables `cart_items` and `meal_details` (B1) |
| `providers/cart_provider.dart` | `items`, `add` (merge + cap 20), `setQty`, `remove` / `restore` (Undo), `clear`, `count`, `totalMillimes`, `refreshPrices` |
| `screens/cart_screen.dart` | Screen #7: `ListView.builder`, +/-, swipe to delete + Undo, Lottie empty state, animated total bar, Checkout |

The bottom bar shows `count` as a `Badge` (`shell/screens/home_shell.dart`).

## Requirements covered

- **Local database (sqflite)**: `core/data/app_database.dart:24`, `services/cart_repository.dart:12` and `:24` (transaction).
- **Provider**: `CartProvider` via `ChangeNotifierProxyProvider` (`lib/main.dart:42`), so it follows the signed-in user.
- **ListView.builder, Dismissible**: `screens/cart_screen.dart:55`.
- **Implicit animation**: total bar `AnimatedContainer` (`screens/cart_screen.dart:130`).
- **Lottie**: empty state (`assets/lottie/empty.json`).

## Likely questions

- **Why sqflite and not shared_preferences?** The cart is a list of rows
  (one per meal) that changes often; a table with a `(uid, meal_id)` key fits,
  and `save` replaces a user's rows in one transaction.
- **Why keep a price in the cart if the server recomputes it?** Only to
  display a total before checkout. `refreshPrices` (`providers/cart_provider.dart:104`)
  compares it with the live menu just before ordering; the worker then
  computes the real total from Firestore.
- **What happens on logout?** `setUser(null)` (`providers/cart_provider.dart:35`)
  empties memory and deletes that user's rows, so the next account starts empty.
- **Why can a line not go above 20?** Same limit as the worker
  (`worker/src/config.js`); `add` returns how many were really added.

## Tests

`test/cart/cart_provider_test.dart` (merge and cap, totals, Undo, price
refresh, logout) with an in-memory repository.
