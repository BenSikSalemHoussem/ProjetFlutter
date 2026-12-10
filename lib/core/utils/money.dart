import 'package:intl/intl.dart';

/// Money is stored as whole millimes (1 TND = 1000 millimes) to avoid
/// rounding errors; it is formatted only for display.
String formatMillimes(int millimes, String locale) {
  final format = NumberFormat.currency(locale: locale, name: 'TND', symbol: 'TND', decimalDigits: 3);
  // English puts the code right before the digits ("TND33.000"): add a space.
  return format.format(millimes / 1000).replaceFirst(RegExp(r'^TND(?=\d)'), 'TND\u00a0');
}

/// "12.5" or "12,500" -> 12500. Call only on a value that passed Validators.priceTnd.
int parseTndToMillimes(String text) {
  final parts = text.trim().replaceAll(',', '.').split('.');
  final whole = int.parse(parts[0]);
  final decimals = parts.length > 1 ? parts[1].padRight(3, '0') : '000';
  return whole * 1000 + int.parse(decimals);
}
