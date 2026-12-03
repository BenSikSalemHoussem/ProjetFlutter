import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Body of a screen whose real content arrives in a later milestone.
/// The route already exists (M1 exit criterion), and shows any argument it got.
class PlaceholderView extends StatelessWidget {
  const PlaceholderView({super.key, required this.milestone, this.argument, this.icon = Icons.construction});

  final String milestone;
  final String? argument;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: scheme.primary),
          const SizedBox(height: 12),
          Text(l.common_comingSoon(milestone), style: Theme.of(context).textTheme.titleMedium),
          if (argument != null) ...[
            const SizedBox(height: 8),
            Text(l.common_argument(argument!), style: TextStyle(color: scheme.outline)),
          ],
        ],
      ),
    );
  }
}
