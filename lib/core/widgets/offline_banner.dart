import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../network/connectivity_service.dart';

/// Thin strip at the top of the shell while the phone has no network
/// (bonus B1). Slides in and out with an AnimatedContainer.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final offline = context.select<ConnectivityService, bool>((c) => c.isOffline);
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      height: offline ? 32 : 0,
      width: double.infinity,
      color: scheme.errorContainer,
      alignment: Alignment.center,
      child: offline
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cloud_off, size: 16, color: scheme.onErrorContainer),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    AppLocalizations.of(context).offline_banner,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                ),
              ],
            )
          : null,
    );
  }
}
