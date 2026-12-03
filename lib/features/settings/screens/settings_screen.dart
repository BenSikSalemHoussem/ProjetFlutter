import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../providers/settings_provider.dart';

/// Screen: language (FR / EN / AR) and theme (system / light / dark).
/// Reached from the Drawer.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _languageNames = {'fr': 'Français', 'en': 'English', 'ar': 'العربية'};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = context.watch<SettingsProvider>();
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text(l.settings_title)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _SectionTitle(l.settings_language),
          for (final code in AppConfig.supportedLanguageCodes)
            RadioListTile<String>(
              value: code,
              groupValue: settings.locale.languageCode,
              title: Text(_languageNames[code]!),
              onChanged: (value) => settings.setLocale(Locale(value!)),
            ),
          const Divider(),
          _SectionTitle(l.settings_theme),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(value: ThemeMode.system, icon: const Icon(Icons.brightness_auto), label: Text(l.settings_themeSystem)),
                ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode), label: Text(l.settings_themeLight)),
                ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode), label: Text(l.settings_themeDark)),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) => settings.setThemeMode(s.first),
            ),
          ),
          // Animated preview swatch: colour and corner radius animate on theme change.
          Padding(
            padding: const EdgeInsets.all(16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              height: 72,
              decoration: BoxDecoration(
                color: isDark ? scheme.primaryContainer : scheme.primary,
                borderRadius: BorderRadius.circular(isDark ? 36 : 12),
              ),
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsetsDirectional.only(start: 20),
              child: Icon(
                isDark ? Icons.dark_mode : Icons.light_mode,
                color: isDark ? scheme.onPrimaryContainer : scheme.onPrimary,
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l.settings_version(AppConfig.appVersion)),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}
