import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/money.dart';
import 'package:paidcheck/core/names.dart';

void main() {
  group('parseAmountToPaisa strictness (PRD 6.7)', () {
    test('rejects more than two decimals', () {
      expect(parseAmountToPaisa('1500.123'), isNull);
    });

    test('rejects a decimal comma instead of guessing', () {
      // "15,00" could be Rs 15.00 (decimal comma) or a typo for 1,500.
      expect(parseAmountToPaisa('15,00'), isNull);
      expect(parseAmountToPaisa('1,5'), isNull);
      expect(parseAmountToPaisa('1,50'), isNull);
    });

    test('rejects misplaced thousands commas', () {
      expect(parseAmountToPaisa('1,5,00'), isNull);
      expect(parseAmountToPaisa(',500'), isNull);
      expect(parseAmountToPaisa('1,500,'), isNull);
      expect(parseAmountToPaisa('1,5000'), isNull);
    });

    test('accepts western and Pakistani lakh grouping', () {
      expect(parseAmountToPaisa('1,500,000'), 150000000);
      expect(parseAmountToPaisa('15,00,000'), 150000000);
      expect(parseAmountToPaisa('1,50,000'), 15000000);
      expect(parseAmountToPaisa('12,34,567.50'), 123456750);
    });

    test('rejects more than one amount, signs and stray text', () {
      expect(parseAmountToPaisa('1500 2000'), isNull);
      expect(parseAmountToPaisa('Rs 1500 Rs 2000'), isNull);
      expect(parseAmountToPaisa('-1500'), isNull);
      expect(parseAmountToPaisa('+1500'), isNull);
      expect(parseAmountToPaisa('1500 PKR'), isNull);
      expect(parseAmountToPaisa('1e3'), isNull);
      expect(parseAmountToPaisa('1 500'), isNull);
    });

    test('currency prefix is case-insensitive and only at the start', () {
      expect(parseAmountToPaisa('rs 10'), 1000);
      expect(parseAmountToPaisa('pkr10'), 1000);
      expect(parseAmountToPaisa('10 Rs'), isNull);
    });

    test('zero parses to 0 so callers can reject it explicitly', () {
      expect(parseAmountToPaisa('0'), 0);
      expect(parseAmountToPaisa('Rs 0.00'), 0);
    });

    test('never uses floating point: large values stay exact', () {
      expect(parseAmountToPaisa('90,071,992,547,409.91'), 9007199254740991);
    });
  });

  group('namesMatchExactly (PRD 6.7: exact, case-insensitive, no fuzzy)', () {
    test('equal ignoring case and whitespace', () {
      expect(namesMatchExactly('Ayesha  Khan', ' ayesha khan '), isTrue);
      expect(namesMatchExactly('AYESHA KHAN', 'ayesha khan'), isTrue);
    });

    test('one letter off is not a match', () {
      expect(namesMatchExactly('Ayesha Khan', 'Aisha Khan'), isFalse);
      expect(namesMatchExactly('Ayesha Khan', 'Ayesha Khann'), isFalse);
    });

    test('titles and initials are not stripped', () {
      expect(namesMatchExactly('Mr Ali Khan', 'Ali Khan'), isFalse);
      expect(namesMatchExactly('Ali K', 'Ali Khan'), isFalse);
    });

    test('masked or missing names are unavailable, even when identical', () {
      expect(namesMatchExactly('Ay**ha Khan', 'Ay**ha Khan'), isFalse);
      expect(namesMatchExactly('Ayesha K•••', 'Ayesha K•••'), isFalse);
      expect(namesMatchExactly('Ayxxxx Khan', 'Ayxxxx Khan'), isFalse);
      expect(namesMatchExactly(null, 'Ali'), isFalse);
      expect(namesMatchExactly('Ali', null), isFalse);
      expect(namesMatchExactly(null, null), isFalse);
      expect(namesMatchExactly('', ''), isFalse);
      expect(namesMatchExactly('   ', '   '), isFalse);
    });
  });

  group('digits', () {
    test('conflict only when both sides have 4+ digits and disagree', () {
      expect(doDigitsConflict('03001234567', '4567'), isFalse);
      expect(doDigitsConflict('03001234567', '9999'), isTrue);
      expect(doDigitsConflict('123', '9999'), isFalse);
      expect(doDigitsConflict(null, '9999'), isFalse);
    });

    test('match is the exact negation of conflict', () {
      for (final pair in [
        ['03001234567', '4567'],
        ['03001234567', '9999'],
        ['12', '3456'],
        [null, '3456'],
      ]) {
        expect(doDigitsMatch(pair[0], pair[1]), !doDigitsConflict(pair[0], pair[1]));
      }
    });

    test('after a mask only the trailing visible digits count', () {
      // "0300****567" shows only 567 reliably, which is under 4 digits.
      expect(normaliseDigits('0300****567'), isNull);
      expect(normaliseDigits('****4567'), '4567');
      expect(normaliseDigits('0300•••4567'), '4567');
      expect(normaliseDigits('0300-123-4567'), '03001234567');
      expect(doDigitsConflict('0300****567', '03001234567'), isFalse);
      expect(doDigitsConflict('****4567', '03001234567'), isFalse);
      expect(doDigitsConflict('****4568', '03001234567'), isTrue);
    });
  });

  group('normaliseTid', () {
    test('uppercases and strips spaces, hyphens and edge punctuation, nothing else', () {
      expect(normaliseTid(' 8t4k-2m9 qxl. '), '8T4K2M9QXL');
      expect(normaliseTid('#abc123:'), 'ABC123');
    });

    test('does not turn O into 0', () {
      expect(normaliseTid('AO0O'), 'AO0O');
    });

    test('empty after stripping is null', () {
      expect(normaliseTid('---'), isNull);
      expect(normaliseTid(''), isNull);
      expect(normaliseTid(null), isNull);
    });
  });
}
