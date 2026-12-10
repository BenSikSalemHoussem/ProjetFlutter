import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../app/route_args.dart';
import '../../../app/routes.dart';
import '../../../core/l10n/messages.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/snack.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../../menu/providers/menu_provider.dart';
import '../../notifications/services/push_service.dart';
import '../providers/orders_provider.dart';
import '../services/payment_gateway.dart';

/// Checkout (screen #8): summary, validated delivery form, payment method,
/// "Place order". The total shown here is an estimate from the cart; the
/// laptop worker computes the real one from Firestore prices.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _address;
  late final TextEditingController _phone;
  final _note = TextEditingController();
  PaymentGateway _gateway = paymentGateways.first;

  @override
  void initState() {
    super.initState();
    // Prefilled from the profile.
    final user = context.read<AuthProvider>().user;
    _address = TextEditingController(text: user?.address ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final orders = context.read<OrdersProvider>();
    final cart = context.read<CartProvider>();
    final auth = context.read<AuthProvider>();
    final gateway = _gateway;

    final result = await orders.checkout(
      cart: cart,
      menu: context.read<MenuProvider>(),
      address: _address.text.trim(),
      phone: _phone.text.replaceAll(' ', ''),
      note: _note.text.trim(),
      paymentMethod: gateway.method,
      pay: (id) => gateway.pay(context, id),
    );
    if (!mounted) return;

    if (result == null) {
      final error = orders.checkoutError;
      if (error != null) showErrorSnack(context, error);
      // Prices changed or the cart became empty: back to the cart to look.
      if (error == Msg.pricesChanged || cart.isEmpty) Navigator.of(context).pop();
      return;
    }

    final orderId = result.orderId;

    // Local "order received" notification right away (not for an unpaid card
    // order: it is not sent to the kitchen yet); the worker's push for the
    // same order replaces it (same notification id).
    final l = AppLocalizations.of(context);
    final number = orderId.substring(0, orderId.length < 6 ? orderId.length : 6).toUpperCase();
    if (result.paid) {
      unawaited(context.read<PushService>().showLocalOrderReceived(
            orderId: orderId,
            uid: auth.user?.uid ?? '',
            title: l.notif_receivedTitle,
            body: l.notif_receivedBody(number),
          ));
    }

    // Remember the delivery details when the profile had none.
    final user = auth.user;
    if (user != null && ((user.address ?? '').isEmpty || (user.phone ?? '').isEmpty)) {
      await auth.updateProfile(
        displayName: user.displayName,
        phone: (user.phone ?? '').isEmpty ? _phone.text : user.phone!,
        address: (user.address ?? '').isEmpty ? _address.text : user.address!,
      );
      if (!mounted) return;
    }
    Navigator.of(context).pushReplacementNamed(Routes.orderConfirmation, arguments: OrderArgs(orderId));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cart = context.watch<CartProvider>();
    final menu = context.watch<MenuProvider>();
    final isPlacing = context.select<OrdersProvider, bool>((o) => o.isPlacing);
    final offline = context.select<ConnectivityService, bool>((c) => c.isOffline);

    return PopScope(
      canPop: !isPlacing, // don't leave while the request is on its way
      child: Scaffold(
        appBar: AppBar(title: Text(l.checkout_title)),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (offline)
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: ListTile(
                    leading: Icon(Icons.wifi_off, color: theme.colorScheme.onErrorContainer),
                    title: Text(l.error_offline, style: TextStyle(color: theme.colorScheme.onErrorContainer)),
                  ),
                ),
              Text(l.checkout_summary, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              for (final item in cart.items)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${item.qty} × ${menu.mealById(item.mealId)?.localizedName(lang) ?? item.name}'),
                  trailing: Text(formatMillimes(item.lineTotal, lang)),
                ),
              const Divider(),
              Row(
                children: [
                  Expanded(child: Text(l.checkout_total, style: theme.textTheme.titleMedium)),
                  Text(formatMillimes(cart.totalMillimes, lang), style: theme.textTheme.titleLarge),
                ],
              ),
              Text(l.checkout_totalHint, style: theme.textTheme.bodySmall),
              const SizedBox(height: 24),
              Text(l.checkout_delivery, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _address,
                enabled: !isPlacing,
                decoration: InputDecoration(labelText: l.profile_address, prefixIcon: const Icon(Icons.home_outlined)),
                keyboardType: TextInputType.streetAddress,
                maxLength: 200,
                minLines: 1,
                maxLines: 3,
                validator: (v) => Validators.address(v)?.text(l),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _phone,
                enabled: !isPlacing,
                decoration: InputDecoration(labelText: l.profile_phone, prefixIcon: const Icon(Icons.phone_outlined)),
                keyboardType: TextInputType.phone,
                validator: (v) => Validators.tunisianPhone(v)?.text(l),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _note,
                enabled: !isPlacing,
                decoration: InputDecoration(labelText: l.checkout_note, prefixIcon: const Icon(Icons.edit_note)),
                maxLength: 200,
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Text(l.checkout_payment, style: theme.textTheme.titleMedium),
              for (final g in paymentGateways)
                RadioListTile<String>(
                  value: g.method,
                  groupValue: _gateway.method,
                  onChanged: isPlacing ? null : (_) => setState(() => _gateway = g),
                  secondary: Icon(g.icon),
                  title: Text(g.label(l)),
                  contentPadding: EdgeInsets.zero,
                ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: isPlacing || offline || cart.isEmpty ? null : _placeOrder,
              child: isPlacing
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
                        const SizedBox(width: 12),
                        Text(l.checkout_sending),
                      ],
                    )
                  : Text(l.checkout_place(formatMillimes(cart.totalMillimes, lang))),
            ),
          ),
        ),
      ),
    );
  }
}
