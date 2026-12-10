import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/config/app_config.dart';
import '../../auth/providers/auth_provider.dart';

/// The Drawer. In Arabic it opens from the right automatically (RTL).
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final scheme = Theme.of(context).colorScheme;
    final name = (user?.displayName.isNotEmpty ?? false) ? user!.displayName : (user?.email ?? '');

    void openRoot(String route) {
      Navigator.of(context).pop(); // close the drawer first
      Navigator.of(context).pushNamed(route);
    }

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: scheme.primary),
            currentAccountPicture: CircleAvatar(
              backgroundColor: scheme.onPrimary,
              child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  style: TextStyle(fontSize: 28, color: scheme.primary)),
            ),
            accountName: Text(name, style: TextStyle(color: scheme.onPrimary)),
            accountEmail: Text(user?.email ?? '', style: TextStyle(color: scheme.onPrimary)),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: Text(l.drawer_settings),
            onTap: () => openRoot(Routes.settings),
          ),
          // Bonus B2: AI meal suggestions.
          ListTile(
            leading: const Icon(Icons.auto_awesome_outlined),
            title: Text(l.drawer_ai),
            onTap: () => openRoot(Routes.aiAssistant),
          ),
          if (auth.isAdmin)
            ListTile(
              leading: const Icon(Icons.admin_panel_settings_outlined),
              title: Text(l.drawer_admin),
              onTap: () => openRoot(Routes.adminOrders),
            ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l.drawer_about),
            onTap: () {
              Navigator.of(context).pop();
              showAboutDialog(
                context: context,
                applicationName: l.appTitle,
                applicationVersion: AppConfig.appVersion,
                applicationIcon: Icon(Icons.restaurant_menu, color: scheme.primary, size: 40),
                children: [Text(l.drawer_aboutText)],
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: scheme.error),
            title: Text(l.drawer_logout, style: TextStyle(color: scheme.error)),
            onTap: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final auth = context.read<AuthProvider>();
    Navigator.of(context).pop(); // close the drawer
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l.drawer_logoutConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.common_cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.drawer_logout)),
        ],
      ),
    );
    if (yes != true) return;
    await auth.signOut();
    rootNavigatorKey.currentState?.pushNamedAndRemoveUntil(Routes.login, (_) => false);
  }
}
