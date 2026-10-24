import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/money.dart';

void main() {
  group('parseAmountToPaisa', () {
    test('parses simple integer', () {
      expect(parseAmountToPaisa('1500'), 150000);
    });

    test('parses with decimal', () {
      expect(parseAmountToPaisa('1500.00'), 150000);
      expect(parseAmountToPaisa('1500.50'), 150050);
      expect(parseAmountToPaisa('0.99'), 99);
    });

    test('parses with commas', () {
      expect(parseAmountToPaisa('1,500'), 150000);
      expect(parseAmountToPaisa('1,500.00'), 150000);
      expect(parseAmountToPaisa('15,000'), 1500000);
    });

    test('parses with Rs prefix', () {
      expect(parseAmountToPaisa('Rs 1,500'), 150000);
      expect(parseAmountToPaisa('Rs.1500'), 150000);
      expect(parseAmountToPaisa('Rs. 1,500.00'), 150000);
    });

    test('parses with PKR prefix', () {
      expect(parseAmountToPaisa('PKR 1,500'), 150000);
      expect(parseAmountToPaisa('PKR 500'), 50000);
    });

    test('returns null for empty/null', () {
      expect(parseAmountToPaisa(null), isNull);
      expect(parseAmountToPaisa(''), isNull);
      expect(parseAmountToPaisa('  '), isNull);
    });

    test('returns null for unparseable', () {
      expect(parseAmountToPaisa('abc'), isNull);
      expect(parseAmountToPaisa('Rs abc'), isNull);
    });

    test('single digit decimal pads to paisa', () {
      expect(parseAmountToPaisa('100.5'), 10050);
    });
  });

  group('formatPaisa', () {
    test('formats basic amounts', () {
      expect(formatPaisa(150000), 'Rs 1,500.00');
      expect(formatPaisa(50000), 'Rs 500.00');
      expect(formatPaisa(99), 'Rs 0.99');
    });

    test('formats zero', () {
      expect(formatPaisa(0), 'Rs 0.00');
    });

    test('formats large amounts with Pakistani comma style', () {
      expect(formatPaisa(10000000), 'Rs 1,00,000.00');
      expect(formatPaisa(100000000), 'Rs 10,00,000.00');
    });
  });
}
