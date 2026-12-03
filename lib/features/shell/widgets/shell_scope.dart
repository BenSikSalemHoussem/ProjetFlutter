import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../settings/providers/settings_provider.dart';

/// Gives the tab screens (each with its own Scaffold/AppBar) a way to open
/// the shell's Drawer, which lives on the outer Scaffold.
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.openDrawer, required super.child});

  final VoidCallback openDrawer;

  static ShellScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ShellScope>()!;

  @override
  bool updateShouldNotify(ShellScope oldWidget) => false;
}

/// AppBar used by the 4 tab roots: drawer button + title + theme toggle.
AppBar shellAppBar(BuildContext context, String title, {PreferredSizeWidget? bottom}) {
  final l = AppLocalizations.of(context);
  return AppBar(
    leading: IconButton(icon: const Icon(Icons.menu), tooltip: l.shell_openMenu, onPressed: ShellScope.of(context).openDrawer),
    title: Text(title),
    bottom: bottom,
    actions: const [ThemeToggleButton()],
  );
}

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return IconButton(
      tooltip: AppLocalizations.of(context).shell_toggleTheme,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, anim) => RotationTransition(turns: anim, child: child),
        child: Icon(
          brightness == Brightness.dark ? Icons.light_mode : Icons.dark_mode,
          key: ValueKey(brightness),
        ),
      ),
      onPressed: () => context.read<SettingsProvider>().toggleTheme(brightness),
    );
  }
}
