# Menu module (M2, student B)

Shows the menu by category and the detail of one meal. It joins two sources
by the meal id (TheMealDB `idMeal`):

| Data | Source | Read with |
|---|---|---|
| Name (EN/FR/AR), category, picture, price, availability | Firestore `meals/{id}` | `MealsService.watchMeals()` (live stream) → `MenuProvider` |
| Ingredients, instructions, cuisine | TheMealDB REST `lookup.php?i={id}` | `HttpMealDbApi.getRecipe()` (`http`) → `FutureBuilder` |

Firestore owns everything about selling; TheMealDB owns only recipe text.
A price change made by the admin appears on every phone at once (stream).

## Files

| File | Role |
|---|---|
| `models/meal.dart` | `Meal` + `localizedName(lang)` (falls back to English) + `fromFirestore` |
| `models/recipe.dart` | `Recipe.fromMealDbJson`: reads the 20 flat slots `strIngredient1..20` / `strMeasure1..20`; `{"meals": null}` → `RecipeNotFound` |
| `services/meals_service.dart` | Firestore `meals` stream (ordered by name; grouped by category in the provider, so no composite index) |
| `services/meal_db_api.dart` | `abstract MealDbApi` + `HttpMealDbApi` (10 s timeout, non-200 → `ApiException`) |
| `providers/menu_provider.dart` | Subscribes while a user is signed in, `mealsByCategory`, `mealById`, `isLoading` / `error` / `retry()`; cleared on logout |
| `screens/menu_screen.dart` | Screen #5: `DefaultTabController` + scrollable `TabBar` (5 categories) + one `ListView.builder` of `MealCard` per tab, in `AsyncView` |
| `screens/meal_detail_screen.dart` | Screen #6: Hero picture, Firestore name/price, recipe `FutureBuilder`, quantity 1–20, "Add" button morph |
| `widgets/meal_card.dart` | Card: `Hero(tag: 'meal-<id>')`, localized name, price, "Unavailable" chip, `AnimatedOpacity`, quick-add |
| `widgets/meal_image.dart` | `CachedNetworkImage` with placeholder / error icon |
| `widgets/category_label.dart` | Category code → translated tab title |
| `widgets/add_to_cart.dart` | Single "add to cart" entry point. **M2: SnackBar only; M3 plugs in `CartProvider`.** |

Data comes from `seed/menu.json` (40 meals, 8 per category, no pork or
alcohol), written by `worker/src/seed.js` (`npm run seed` in `worker/`).
`npm run set-available -- <id> <true|false>` flips availability until the admin
screen exists (M3).

## Requirements covered

- **REST API with `http`**: `services/meal_db_api.dart:24`.
- **`FutureBuilder` + `ListView.builder`**: `screens/meal_detail_screen.dart:168` and `:199`.
- **Loading / error + Retry / empty states**: `FutureBuilder` branches in `meal_detail_screen.dart`, `AsyncView` in `menu_screen.dart`.
- **TabBar**: `screens/menu_screen.dart:24` (`DefaultTabController`) and `:30`.
- **Hero animation**: `widgets/meal_card.dart:37` → `screens/meal_detail_screen.dart:107`. In the nested navigator it needs `HeroController` (`shell/widgets/menu_tab_navigator.dart:21`).
- **Passing arguments**: `MealArgs(mealId, heroTag)` pushed by the card, read by the detail screen.
- **Implicit animations**: `AnimatedOpacity` (unavailable card), `AnimatedContainer` (Add button morph, `meal_detail_screen.dart:304`), `AnimatedSwitcher` (button label).
- **Provider**: `MenuProvider` registered with `ChangeNotifierProxyProvider` in `lib/main.dart:30`.
- **Translations / RTL**: names in 3 languages from Firestore, all labels in the ARB files; API text is forced left-to-right inside Arabic.

## Likely questions

- **Why `FutureBuilder` here and Provider elsewhere?** The recipe is read
  once, for one screen, and nothing else needs it: a `Future` kept in the
  screen's state is enough. The menu is shared (list, detail, later cart and
  admin) and changes live, so it lives in a provider fed by a stream.
- **Why is the future created in `initState`, not in `build`?** `build` runs
  again on every theme change, price update or keyboard event; creating the
  future there would send a new HTTP request each time. Retry replaces it with
  `setState`.
- **Why not take the price from TheMealDB?** It has no prices. The admin must
  be able to change price and availability, so they live in Firestore, which
  the rules protect (only an admin can edit them, only those two fields).
- **What happens offline?** The menu stays visible from Firestore's cache; the
  recipe shows "No internet connection" with Retry (`SocketException` →
  `Msg.network`, timeout → `Msg.timeout`).
- **How is the menu cleared on logout?** The proxy provider calls
  `setUser(null)`, which cancels the stream and empties the list, so the next
  account never sees stale data.

## Tests

`test/menu/recipe_test.dart` (parsing, `{"meals": null}`, HTTP 200/503,
error mapping with a `MockClient`) and `test/menu/meal_test.dart`
(`localizedName` fallback).
