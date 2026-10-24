import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/names.dart';

void main() {
  group('normaliseTid', () {
    test('uppercases', () {
      expect(normaliseTid('abc123'), 'ABC123');
    });

    test('strips spaces and hyphens', () {
      expect(normaliseTid('ABC 123 DEF'), 'ABC123DEF');
      expect(normaliseTid('ABC-123-DEF'), 'ABC123DEF');
    });

    test('strips leading/trailing punctuation', () {
      expect(normaliseTid('#ABC123#'), 'ABC123');
      expect(normaliseTid('..ABC123..'), 'ABC123');
    });

    test('returns null for empty/null', () {
      expect(normaliseTid(null), isNull);
      expect(normaliseTid(''), isNull);
      expect(normaliseTid('  '), isNull);
    });

    test('no O→0 substitution', () {
      expect(normaliseTid('O0O0'), 'O0O0');
    });
  });

  group('normaliseName', () {
    test('trims and case-folds', () {
      expect(normaliseName('  Ahmed Khan  '), 'ahmed khan');
    });

    test('collapses whitespace', () {
      expect(normaliseName('Ahmed   Khan'), 'ahmed khan');
    });

    test('returns null for empty/null', () {
      expect(normaliseName(null), isNull);
      expect(normaliseName(''), isNull);
    });

    test('no fuzzy matching — different names stay different', () {
      expect(normaliseName('Ahmed'), isNot(equals(normaliseName('Ahmad'))));
    });
  });

  group('isNameMasked', () {
    test('detects asterisk masking', () {
      expect(isNameMasked('A***d Khan'), true);
    });

    test('detects bullet masking', () {
      expect(isNameMasked('A••••d Khan'), true);
    });

    test('detects x-run masking', () {
      expect(isNameMasked('Axxxxx Khan'), true);
    });

    test('unmasked name returns false', () {
      expect(isNameMasked('Ahmed Khan'), false);
    });

    test('null returns true (unavailable)', () {
      expect(isNameMasked(null), true);
    });
  });

  group('normaliseDigits', () {
    test('keeps only digits', () {
      expect(normaliseDigits('0300-1234567'), '03001234567');
    });

    test('returns null if fewer than 4 digits', () {
      expect(normaliseDigits('123'), isNull);
      expect(normaliseDigits('abc'), isNull);
    });

    test('returns digits with 4+', () {
      expect(normaliseDigits('1234'), '1234');
      expect(normaliseDigits('(03001234567)'), '03001234567');
    });

    test('returns null for null', () {
      expect(normaliseDigits(null), isNull);
    });
  });

  group('doDigitsMatch', () {
    test('shorter is suffix of longer', () {
      expect(doDigitsMatch('03001234567', '1234567'), true);
    });

    test('exact match', () {
      expect(doDigitsMatch('03001234567', '03001234567'), true);
    });

    test('not a suffix', () {
      expect(doDigitsMatch('03001234567', '9999999'), false);
    });

    test('either null/short → treated as match (unavailable)', () {
      expect(doDigitsMatch(null, '03001234567'), true);
      expect(doDigitsMatch('03001234567', null), true);
      expect(doDigitsMatch('123', '03001234567'), true);
    });
  });

  group('doDigitsConflict', () {
    test('both have digits and differ → conflict', () {
      expect(doDigitsConflict('03001234567', '03009999999'), true);
    });

    test('both have digits and match → no conflict', () {
      expect(doDigitsConflict('03001234567', '1234567'), false);
    });

    test('either unavailable → no conflict', () {
      expect(doDigitsConflict(null, '03001234567'), false);
      expect(doDigitsConflict('03001234567', '123'), false);
    });
  });
}
