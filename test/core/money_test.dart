import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/core/utils/money.dart';

/// intl uses no-break spaces and an RTL mark in Arabic; compare plain text.
String plain(String s) => s.replaceAll(RegExp('[  ]'), ' ').replaceAll('‏', '');

void main() {
  group('formatMillimes', () {
    test('French: comma decimals, TND after', () {
      expect(plain(formatMillimes(33000, 'fr')), '33,000 TND');
      expect(plain(formatMillimes(1234567, 'fr')), '1 234,567 TND');
      expect(plain(formatMillimes(500, 'fr')), '0,500 TND');
    });
    test('English: TND before, with a space', () {
      expect(plain(formatMillimes(33000, 'en')), 'TND 33.000');
      expect(plain(formatMillimes(1234567, 'en')), 'TND 1,234.567');
    });
    test('Arabic: Latin digits, TND after', () {
      expect(plain(formatMillimes(33000, 'ar')), '33.000 TND');
      expect(plain(formatMillimes(500, 'ar')), '0.500 TND');
    });
  });

  group('parseTndToMillimes', () {
    test('dot or comma, 0 to 3 decimals', () {
      expect(parseTndToMillimes('12'), 12000);
      expect(parseTndToMillimes('12.5'), 12500);
      expect(parseTndToMillimes('12,500'), 12500);
      expect(parseTndToMillimes(' 0.005 '), 5);
      expect(parseTndToMillimes('29,5'), 29500);
    });
    test('round trip with French formatting', () {
      expect(parseTndToMillimes(plain(formatMillimes(29500, 'fr')).replaceAll(' TND', '')), 29500);
    });
  });
}
