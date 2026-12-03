import '../l10n/messages.dart';

/// Pure form validators. Each returns null when the value is valid, or the
/// [Msg] to show under the field. Used by every form in the app.
class Validators {
  Validators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phone = RegExp(r'^(\+216)?\d{8}$');
  static final RegExp _price = RegExp(r'^\d{1,3}([.,]\d{1,3})?$');

  static Msg? required(String? v) => (v == null || v.trim().isEmpty) ? Msg.required : null;

  static Msg? email(String? v) {
    if (required(v) != null) return Msg.required;
    return _email.hasMatch(v!.trim()) ? null : Msg.email;
  }

  /// 8+ characters with at least one letter and one digit.
  static Msg? password(String? v) {
    if (v == null || v.isEmpty) return Msg.required;
    final ok = v.length >= 8 && v.contains(RegExp(r'[A-Za-z]')) && v.contains(RegExp(r'\d'));
    return ok ? null : Msg.password;
  }

  static Msg? confirmPassword(String? v, String original) {
    if (v == null || v.isEmpty) return Msg.required;
    return v == original ? null : Msg.passwordMismatch;
  }

  /// Tunisian mobile: 8 digits, optionally prefixed by +216. Spaces ignored.
  static Msg? tunisianPhone(String? v) {
    if (required(v) != null) return Msg.required;
    return _phone.hasMatch(v!.replaceAll(' ', '')) ? null : Msg.phone;
  }

  static Msg? address(String? v) {
    if (required(v) != null) return Msg.required;
    return v!.trim().length >= 10 ? null : Msg.address;
  }

  /// Price in TND: positive, up to 3 decimals, at most 999.999.
  static Msg? priceTnd(String? v) {
    if (required(v) != null) return Msg.required;
    final s = v!.trim();
    if (!_price.hasMatch(s)) return Msg.price;
    final value = double.parse(s.replaceAll(',', '.'));
    return value > 0 ? null : Msg.price;
  }
}
