# Offline bonus (B1, student B)

Spec bonus: "Local database (sqflite, Hive) for offline use".

## What works without network

| Thing | How | Where |
|---|---|---|
| Menu list (names, prices, availability) | Firestore keeps a local copy of what it already read (offline persistence, on by default on Android) | `menu/services/meals_service.dart` |
| Meal photos | disk cache of `cached_network_image` | `menu/widgets/meal_image.dart` |
| **Recipes** (ingredients, instructions) | **sqflite** table `meal_details`, 7-day cache | `cached_meal_db_api.dart`, `recipe_cache.dart` |
| **Cart** | **sqflite** table `cart_items` (since M3) | `cart/services/cart_repository.dart` |
| "You are offline" strip | `ConnectivityService` (connectivity_plus) + `AnimatedContainer` | `core/widgets/offline_banner.dart`, shell |
| Checkout, admin edits | disabled with a message while offline (need the server) | `checkout_screen.dart`, admin screens |

## The recipe cache rule

```text
getRecipe(id)
  cached and younger than 7 days -> cached copy, no network call
  otherwise                      -> TheMealDB; the answer is saved (id, json, fetched_at)
  network fails, older copy      -> that copy + "Copie hors ligne du <date>"
  network fails, nothing cached  -> error + "Réessayer" (as before)
```

- The raw API JSON is stored, and parsed with the same
  `Recipe.fromMealDbJson` as online data, so there is one parser.
- An unknown meal (`{"meals": null}`) is never cached.
- A broken cache (read or write error) is ignored: the screen still works
  online.
- Tested without a phone: `test/bonus/cached_meal_db_api_test.dart` (fake
  network + in-memory cache, fake clock).

## Demo (airplane mode)

1. Online: open one or two meals (they get cached).
2. Airplane mode on: the red strip "Hors ligne : menu et recettes en cache"
   slides in at the bottom. The menu and photos are still there.
3. Open a meal opened before: full recipe. Open a new one: "Pas de connexion
   Internet" + Réessayer.
4. Add to cart works (local). Checkout says it needs a connection.
5. Airplane mode off: the strip slides away, Réessayer loads the recipe.

## Remove the bonus

Use `HttpMealDbApi()` again in `meal_detail_screen.dart` (`_api`), remove
`OfflineBanner` from `home_shell.dart`, delete this folder and the two ARB
keys `offline_banner`, `meal_offlineCopy`. `sqflite` stays: the cart uses it.
