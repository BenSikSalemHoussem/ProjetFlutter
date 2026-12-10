import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

import '../../../app/route_args.dart';
import '../../../app/routes.dart';
import '../../../core/utils/money.dart';
import '../../ads/services/ads_service.dart';
import '../../shell/screens/home_shell.dart';
import '../models/order.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_lines.dart';

/// Order confirmation (screen #9), reached with pushReplacementNamed and a
/// typed [OrderArgs]. Shows the total computed by the worker.
class OrderConfirmationScreen extends StatefulWidget {
  const OrderConfirmationScreen({super.key, required this.args});
  final OrderArgs args;

  @override
  State<OrderConfirmationScreen> createState() => _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen> {
  late final Stream<Order?> _order = context.read<OrdersProvider>().service.watchOrder(widget.args.orderId);

  // Leaving this screen (either button or Back) shows the test interstitial,
  // at most once per order.
  void _showAd() => AdsService.instance.showInterstitialOnce(widget.args.orderId);

  void _backToMenu() {
    _showAd();
    shellTabRequest.value = 0; // land on the Menu tab, not the (now empty) cart
    Navigator.of(context).popUntil((r) => r.settings.name == Routes.home || r.isFirst);
  }

  void _track() {
    _showAd();
    Navigator.of(context).pushReplacementNamed(Routes.orderTracking, arguments: OrderArgs(widget.args.orderId));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _backToMenu();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l.confirmation_title), automaticallyImplyLeading: false),
        body: StreamBuilder<Order?>(
          stream: _order,
          builder: (context, snap) {
            final order = snap.data;
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Lottie.asset('assets/lottie/success.json', height: 160, repeat: false),
                Text(l.confirmation_thanks, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                if (order == null)
                  const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
                else ...[
                  Text(l.order_number(order.number), textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    formatMillimes(order.totalMillimes, lang),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: 24),
                  OrderLines(order: order),
                ],
              ],
            );
          },
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: _backToMenu,
                    child: Text(l.confirmation_backToMenu),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: _track,
                    child: Text(l.confirmation_track),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
