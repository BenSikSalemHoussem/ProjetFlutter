import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/providers/settings_provider.dart';
import 'routes.dart';

/// Root widget: theme, language (with RTL for Arabic) and named routes.
class FoodorderApp extends StatelessWidget {
  const FoodorderApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: [for (final code in AppConfig.supportedLanguageCodes) Locale(code)],
      // AppLocalizations + the Material, Widgets and Cupertino delegates.
      // The Widgets delegate is what flips the layout right-to-left for Arabic.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      initialRoute: Routes.splash,
      onGenerateRoute: onGenerateRoute,
    );
  }
}
