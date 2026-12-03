import 'package:flutter_gen/gen_l10n/app_localizations.dart';

/// Every message that code (validators, providers, error mapping) can return.
/// Code returns a [Msg]; only widgets turn it into text, in the current language.
enum Msg {
  required,
  email,
  password,
  passwordMismatch,
  phone,
  address,
  price,
  invalidCredential,
  emailInUse,
  weakPassword,
  tooManyRequests,
  network,
  timeout,
  serverTimeout,
  orderRejected,
  mealUnavailable,
  pricesChanged,
  offline,
  permissionDenied,
  unavailable,
  userDisabled,
  generic;

  String text(AppLocalizations l) {
    switch (this) {
      case Msg.required:
        return l.error_required;
      case Msg.email:
        return l.error_email;
      case Msg.password:
        return l.error_password;
      case Msg.passwordMismatch:
        return l.error_passwordMismatch;
      case Msg.phone:
        return l.error_phone;
      case Msg.address:
        return l.error_address;
      case Msg.price:
        return l.error_price;
      case Msg.invalidCredential:
        return l.error_invalidCredential;
      case Msg.emailInUse:
        return l.error_emailInUse;
      case Msg.weakPassword:
        return l.error_weakPassword;
      case Msg.tooManyRequests:
        return l.error_tooManyRequests;
      case Msg.network:
        return l.error_network;
      case Msg.timeout:
        return l.error_timeout;
      case Msg.serverTimeout:
        return l.error_serverTimeout;
      case Msg.orderRejected:
        return l.error_orderRejected;
      case Msg.mealUnavailable:
        return l.error_mealUnavailable;
      case Msg.pricesChanged:
        return l.error_pricesChanged;
      case Msg.offline:
        return l.error_offline;
      case Msg.permissionDenied:
        return l.error_permissionDenied;
      case Msg.unavailable:
        return l.error_unavailable;
      case Msg.userDisabled:
        return l.error_userDisabled;
      case Msg.generic:
        return l.error_generic;
    }
  }
}
