# Settings module (M1, student A)

Language (Français / English / العربية, Arabic right-to-left) and theme
(system / light / dark), kept after the app is closed.

## How it works

```text
main()  ──► await SettingsProvider.load()      (shared_preferences)
              saved language?  else phone language if fr/en/ar, else "fr"
              saved theme?     else ThemeMode.system
        ──► runApp(...)        first frame already has the right language,
                               text direction and theme

SettingsScreen ──► setLocale / setThemeMode ──► notifyListeners()
                     │                            └─► FoodorderApp rebuilds
                     │                                (MaterialApp.locale / themeMode)
                     └─► prefs "settings.locale" / "settings.theme"
AuthProvider listens to SettingsProvider ──► users/{uid}.locale (signed in only)
```

- **Loaded before `runApp`** (`lib/main.dart`). If it were loaded
  inside the app, the first frames would show French/light and then switch:
  a visible flash, and in Arabic the whole layout would jump from left to
  right.
- **Why shared_preferences:** two small key/value strings, no table needed
  (the cart uses sqflite because it is a list of rows).
- **Language also goes to Firestore.** The phone keeps the choice locally,
  but the laptop worker sends the push texts, and it cannot read the phone.
  `AuthProvider` listens to this provider and writes `users/{uid}.locale`
  when it differs (`../auth/providers/auth_provider.dart`), and again at
  each sign-in (`:41`). The worker picks the FR/EN/AR text from it.
- **Right-to-left for Arabic:** `MaterialApp` gets `locale` and the
  generated `AppLocalizations.localizationsDelegates` (which include the
  Widgets delegate). For `ar` the text direction becomes RTL: the Drawer
  opens from the right, back arrows flip. Layouts use
  `EdgeInsetsDirectional` / `AlignmentDirectional` so paddings flip too.
- **Texts** come from `lib/core/l10n/app_fr.arb`, `app_en.arb`, `app_ar.arb`
  (gen-l10n, `l10n.yaml`; on Flutter 3.16 the import is
  `package:flutter_gen/gen_l10n/app_localizations.dart`). Keys are prefixed
  by module (`settings_`, `auth_`, …).
- **Theme:** Material 3, light and dark built from one seed colour
  (`core/theme/app_theme.dart`, deep orange `0xFFE65100`). Besides this
  screen, the AppBar of each tab has a quick toggle (`ThemeToggleButton` in
  `../shell/widgets/shell_scope.dart`) that flips light ↔ dark from what is
  shown now (`toggleTheme`).
- **Nothing happens if the value does not change** (`setLocale` /
  `setThemeMode` return early), so no useless rebuild or write.

## Files

| File | Role |
|---|---|
| `providers/settings_provider.dart` | `load()` before `runApp`, `locale`, `themeMode`, `setLocale`, `setThemeMode`, `toggleTheme` |
| `screens/settings_screen.dart` | Screen (Drawer → Settings): language `RadioListTile`s, theme `SegmentedButton`, animated preview, app version |
| `../../app/app.dart` | `MaterialApp` reads `locale`, `themeMode`, `supportedLocales` |
| `../../core/theme/app_theme.dart` | light and dark `ThemeData` |
| `../../core/config/app_config.dart` | `supportedLanguageCodes` (`fr`, `en`, `ar`), `appVersion` |

## Requirements covered

- **Multilingual + RTL**: `app/app.dart`, ARB files in `core/l10n/`.
- **Light / dark theme**: `app/app.dart`, `screens/settings_screen.dart`.
- **Local storage (shared_preferences)**: `providers/settings_provider.dart`.
- **Implicit animation**: preview swatch `AnimatedContainer`
  (`screens/settings_screen.dart`), colour and corner radius animate.
- **Provider**: `ChangeNotifierProvider.value` in `lib/main.dart`.

## Likely questions

- **Where is the language stored?** On the phone (shared_preferences, key
  `settings.locale`) and, for a signed-in user, in `users/{uid}.locale` for
  the push texts.
- **What is the language on first launch?** The phone's language if the app
  supports it, otherwise French.
- **Why `ThemeMode.system` by default?** The app follows the phone until the
  user chooses.

## Test it by hand

1. Drawer → Settings → العربية: every text is in Arabic, the Drawer opens
   from the right, the back arrow points right.
2. Choose *Dark*: the swatch animates (colour and rounded corners).
3. Kill the app and reopen it: Arabic and dark from the first frame
   (splash included), no flash.
4. Signed in: in the Firebase console `users/{uid}.locale` is `ar`. Place an
   order with the worker running (`cd worker && npm start`): the push is in
   Arabic.
5. Tap the sun/moon icon in a tab's AppBar: the theme flips.
