import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:lottie/lottie.dart';

import '../l10n/messages.dart';

/// One widget for the three states every list or detail screen needs:
/// loading (spinner), error (message + Retry) and empty (animation + text).
class AsyncView extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.isLoading,
    required this.child,
    this.error,
    this.isEmpty = false,
    this.onRetry,
    this.emptyMessage,
    this.emptyLottie,
  });

  final bool isLoading;
  final Msg? error;
  final bool isEmpty;
  final VoidCallback? onRetry;
  final String? emptyMessage;
  final String? emptyLottie;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
              const SizedBox(height: 12),
              Text(error!.text(l), textAlign: TextAlign.center),
              if (onRetry != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(l.common_retry)),
              ],
            ],
          ),
        ),
      );
    }
    if (isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emptyLottie != null) Lottie.asset(emptyLottie!, height: 140, repeat: true),
            Text(emptyMessage ?? l.common_empty, textAlign: TextAlign.center),
          ],
        ),
      );
    }
    return child;
  }
}
