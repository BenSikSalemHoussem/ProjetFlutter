import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../core/config/app_config.dart';
import '../../core/widgets/snack.dart';
import '../../features/ads/services/ads_service.dart';
import '../../features/orders/services/payment_gateway.dart';
import 'payment_service.dart';

/// Card payment in Stripe TEST mode (bonus B3), called once the order exists:
///  1. worker creates the PaymentIntent (amount = stored total, in EUR)
///  2. Stripe's payment sheet: the customer types the test card 4242 ...
///  3. worker checks with Stripe and marks the order "paid".
/// Never throws: the order already exists, so a failed or cancelled payment
/// only leaves it "pending" (Pay now button on the order) and shows a SnackBar.
class StripeGateway implements PaymentGateway {
  const StripeGateway();

  static bool _ready = false;

  @override
  String get method => 'card';

  @override
  String label(AppLocalizations l) => l.checkout_card;

  @override
  IconData get icon => Icons.credit_card;

  @override
  Future<bool> pay(BuildContext context, String orderId) async {
    final l = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    final service = PaymentService();
    void snack(String text) {
      if (context.mounted) showMessageSnack(context, text);
    }

    AdsService.instance.paymentInProgress = true; // no interstitial over the sheet
    try {
      if (!_ready) {
        Stripe.publishableKey = AppConfig.stripePublishableKey;
        await Stripe.instance.applySettings();
        _ready = true;
      }
      final clientSecret = await service.start(uid, orderId);
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: l.appTitle,
          style: dark ? ThemeMode.dark : ThemeMode.light,
        ),
      );
      await Stripe.instance.presentPaymentSheet();
      // The sheet says "paid", but only the worker's check with Stripe counts.
      final status = await service.confirm(uid, orderId);
      if (status == 'paid') {
        snack(l.payment_success);
        return true;
      }
      snack(status == 'failed' ? l.payment_failed : l.payment_error);
      return false;
    } on StripeException catch (e) {
      debugPrint('stripe: ${e.error.code} ${e.error.message}');
      snack(e.error.code == FailureCode.Canceled ? l.payment_cancelled : (e.error.localizedMessage ?? l.payment_error));
      return false;
    } catch (e) {
      debugPrint('payment failed: $e');
      snack(l.payment_error);
      return false;
    } finally {
      AdsService.instance.paymentInProgress = false;
    }
  }
}
