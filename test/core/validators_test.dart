import 'package:flutter_test/flutter_test.dart';
import 'package:foodorder/core/l10n/messages.dart';
import 'package:foodorder/core/utils/validators.dart';

void main() {
  test('required', () {
    expect(Validators.required(null), Msg.required);
    expect(Validators.required('   '), Msg.required);
    expect(Validators.required('x'), isNull);
  });

  test('email', () {
    expect(Validators.email(''), Msg.required);
    expect(Validators.email('client.demo@foodorder.test'), isNull);
    expect(Validators.email(' a@b.tn '), isNull);
    for (final bad in ['abc', 'a@b', '@b.tn', 'a b@c.tn', 'a@b .tn']) {
      expect(Validators.email(bad), Msg.email, reason: bad);
    }
  });

  test('password: 8+ chars, a letter and a digit', () {
    expect(Validators.password(''), Msg.required);
    expect(Validators.password('abc12345'), isNull);
    expect(Validators.password('abc1234'), Msg.password); // 7 chars
    expect(Validators.password('abcdefgh'), Msg.password); // no digit
    expect(Validators.password('12345678'), Msg.password); // no letter
  });

  test('confirmPassword', () {
    expect(Validators.confirmPassword('', 'abc12345'), Msg.required);
    expect(Validators.confirmPassword('abc12345', 'abc12345'), isNull);
    expect(Validators.confirmPassword('abc12346', 'abc12345'), Msg.passwordMismatch);
  });

  test('tunisianPhone: 8 digits, optional +216, spaces ignored', () {
    expect(Validators.tunisianPhone(''), Msg.required);
    for (final ok in ['22123456', '+21622123456', '22 123 456', '+216 22 123 456']) {
      expect(Validators.tunisianPhone(ok), isNull, reason: ok);
    }
    for (final bad in ['2212345', '221234567', '0021622123456', '22-123-456', 'abcdefgh']) {
      expect(Validators.tunisianPhone(bad), Msg.phone, reason: bad);
    }
  });

  test('address: at least 10 characters', () {
    expect(Validators.address(''), Msg.required);
    expect(Validators.address('12 rue X'), Msg.address); // 8
    expect(Validators.address('12 rue de Marseille, Tunis'), isNull);
  });

  test('priceTnd: > 0, up to 3 decimals, at most 999.999', () {
    expect(Validators.priceTnd(''), Msg.required);
    for (final ok in ['29.5', '29,500', '1', '999.999', '0.001']) {
      expect(Validators.priceTnd(ok), isNull, reason: ok);
    }
    for (final bad in ['0', '0.000', '-1', '1000', '1.2345', 'abc', '1.']) {
      expect(Validators.priceTnd(bad), Msg.price, reason: bad);
    }
  });
}
