# Shell module (M1, student C; banner M5, student B)

The signed-in home (`/home`): Drawer, BottomNavigationBar with 4 tabs,
the banner ad, and the place where notification taps are allowed to open.

## How it works

```text
/  SplashScreen ──► /home  HomeShell   (or /login when signed out)
                     Scaffold
                     ├─ drawer: AppDrawer  Settings · Admin (if admin) · About · Logout
                     ├─ body: Column
                     │    ├─ IndexedStack(index)
                     │    │    0 Menu    ─► MenuTabNavigator (nested Navigator + HeroController)
                     │    │                   "/" MenuScreen ──► "meal" MealDetailScreen(MealArgs)
                     │    │    1 Cart · 2 Orders · 3 Profile
                     │    └─ BannerAdWidget (M5)
                     └─ BottomNavigationBar  (Cart icon with a Badge = cart count)
```

- **IndexedStack keeps every tab alive:** switching tabs does not rebuild
  them, so scroll position, the open meal in the Menu tab and text typed in
  Profile are kept.
- **Nested Navigator for the Menu tab only** (`widgets/menu_tab_navigator.dart`):
  opening a meal keeps the bottom bar and the banner visible. A nested
  Navigator has no `HeroController` of its own, so one is added as an
  observer, otherwise the picture's Hero animation would not fly. Other
  screens (checkout, tracking, settings, admin) are root routes and cover
  the shell.
- **Android Back** (`PopScope(canPop: false)` + `onPopInvoked`, the
  Flutter 3.16 API; `screens/home_shell.dart`):
  1. Drawer open → close it;
  2. on Menu with a meal open → pop the nested Navigator;
  3. on another tab → go back to Menu;
  4. otherwise → leave the app (`SystemNavigator.pop()`).
- **Tapping Menu while on Menu** returns to the meal list (`popUntil(isFirst)`).
- **Opening the Drawer from a tab:** each tab has its own `Scaffold` and
  AppBar, but the Drawer belongs to the shell's Scaffold. `ShellScope` (an
  `InheritedWidget`) gives the tabs an `openDrawer` callback; `shellAppBar`
  builds the AppBar with the Drawer button, the title and the theme toggle.
  In Arabic the Drawer opens from the right (RTL).
- **Cart badge:** `context.select<CartProvider, int>((c) => c.count)` so
  the shell rebuilds only when the count changes.
- **`shellTabRequest`** (a global `ValueNotifier<int>`, -1 = nothing): lets
  a screen pushed over the shell choose the tab shown when it comes back.
  The order confirmation sets it to 0, so "Back to menu" lands on Menu
  instead of the now empty cart.
- **Notifications (M4):** the shell tells `NotificationRouter` it is on
  screen and for which uid (`attachShell`, after the frame), and again when
  the uid changes (right after sign-in the profile is still loading); it
  detaches in `dispose` (logout). A tap received earlier waits until then.
- **Logout** (Drawer, with a confirmation dialog): `AuthProvider.signOut()`
  (removes the FCM token first), then `/login` replaces the whole stack via
  `rootNavigatorKey`.
- **Banner (M5):** `BannerAdWidget` under the `IndexedStack`, so it shows on
  all four tabs and takes no space until an ad is loaded (`../ads/README.md`).

## Files

| File | Role |
|---|---|
| `screens/home_shell.dart` | `HomeShell`: Scaffold, IndexedStack, BottomNavigationBar + Badge, Back handling, banner, `shellTabRequest`, NotificationRouter attach/detach |
| `widgets/menu_tab_navigator.dart` | Nested Navigator of the Menu tab, routes `/` and `meal`, `HeroController` |
| `widgets/app_drawer.dart` | Drawer: header (initial, name, e-mail), Settings, Admin (admins only), About dialog, Logout with confirmation |
| `widgets/shell_scope.dart` | `ShellScope` (open the Drawer), `shellAppBar`, `ThemeToggleButton` (`AnimatedSwitcher` + rotation) |
| `../../app/routes.dart` | Root named routes, `onGenerateRoute`, `rootNavigatorKey` |
| `../../app/route_args.dart` | Typed arguments `MealArgs(mealId, heroTag)`, `OrderArgs(orderId)` |

## Requirements covered

- **Drawer**: `widgets/app_drawer.dart`.
- **BottomNavigationBar**: `screens/home_shell.dart`.
- **Nested navigation + Hero**: `widgets/menu_tab_navigator.dart`.
- **Named routes + arguments**: `app/routes.dart`, `MealArgs` read at
  `widgets/menu_tab_navigator.dart`.
- **Animated theme toggle** (`AnimatedSwitcher` + `RotationTransition`):
  `widgets/shell_scope.dart`.

## Likely questions

- **Why not a nested Navigator in every tab?** Only the Menu tab has a
  real list → detail flow; four navigators would mean more code for Back,
  Hero and notification routing (design, Alternative M). The other tabs
  push root routes (checkout, tracking).
- **Why `PopScope` and not `WillPopScope`?** `WillPopScope` is deprecated
  in Flutter 3.16; `PopScope` + `onPopInvoked` is its replacement there.
- **Why does a notification tap not open from the splash?** The splash
  replaces itself with `/home`, which would remove the pushed screen; the
  shell flushes the pending tap once it is on screen.

## Test it by hand

1. Sign in (`ACCOUNTS.md`). Open a meal from the Menu tab: the bottom bar
   stays, the picture flies (Hero).
2. Go to Profile, then Back: Menu tab, meal still open. Back: the list.
   Back again: the app closes.
3. Add a meal: the Cart icon shows a badge with the count.
4. Open the Drawer from any tab; in Arabic it opens from the right.
5. Admin account: the Drawer shows *Admin*; customer account: it does not.
6. Logout → Cancel keeps you in; Logout → confirm goes to the login screen,
   and Back there does not return to the shell.
