/// Parses the date/time printed on a receipt using the rule file's format
/// strings (PRD §8.3 `date_formats`). Pure, no `intl`.
///
/// Supported tokens: `yyyy`, `MMMM` (January..December), `MMM` (Jan..Dec), `MM`, `dd` (two digits), `D` (one or two),
/// `HH` (24-hour), `hh` (12-hour, one or two digits, needs `AMPM`), `mm`, `ss`, `AMPM`.
/// A space in a format matches any run of spaces. Everything else is matched literally.
library;

const _months = {
  'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
  'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
};

class _Compiled {
  final RegExp regex;
  final List<String> tokens;

  _Compiled(this.regex, this.tokens);
}

const _fullMonths = {
  'january': 1, 'february': 2, 'march': 3, 'april': 4, 'may': 5, 'june': 6,
  'july': 7, 'august': 8, 'september': 9, 'october': 10, 'november': 11, 'december': 12,
};

final _cache = <String, _Compiled>{};

_Compiled _compile(String format) => _cache.putIfAbsent(format, () {
      final tokens = <String>[];
      final buf = StringBuffer();
      var i = 0;
      while (i < format.length) {
        String? token;
        for (final t in const ['yyyy', 'MMMM', 'MMM', 'MM', 'dd', 'HH', 'hh', 'mm', 'ss', 'AMPM', 'D']) {
          if (format.startsWith(t, i)) {
            token = t;
            break;
          }
        }
        if (token == null) {
          buf.write(format[i] == ' ' ? r'\s+' : RegExp.escape(format[i]));
          i++;
          continue;
        }
        tokens.add(token);
        buf.write(switch (token) {
          'yyyy' => r'(\d{4})',
          'MMMM' => r'([A-Za-z]{3,9})',
          'MMM' => r'([A-Za-z]{3})',
          'AMPM' => r'(AM|PM)',
          'D' || 'hh' => r'(\d{1,2})',
          _ => r'(\d{2})',
        });
        i += token.length;
      }
      // A 24-hour format must not read the front of a 12-hour time (11:31 PM is not 11:31).
      final noMeridiem = tokens.contains('AMPM') ? '' : r'(?!\s*[AP]M\b)';
      return _Compiled(
        RegExp('(?<!\\d)$buf(?!\\d)$noMeridiem', caseSensitive: false),
        tokens,
      );
    });

/// Every valid date/time in [line] that fits [format], as UTC epoch ms.
/// [utcOffsetMinutes] is the local offset of the time shown on the receipt.
/// Impossible dates (31 Feb, hour 25, unknown month) are skipped, not guessed.
Iterable<int> parseReceiptTimes(String line, String format, int utcOffsetMinutes) sync* {
  final c = _compile(format);
  for (final m in c.regex.allMatches(line)) {
    var year = 1970, month = 1, day = 1, hour = 0, minute = 0, second = 0;
    var valid = true;
    int? hour12;
    String? meridiem;
    for (var i = 0; i < c.tokens.length; i++) {
      final v = m.group(i + 1)!;
      switch (c.tokens[i]) {
        case 'yyyy':
          year = int.parse(v);
        case 'MMMM':
          final n = _fullMonths[v.toLowerCase()];
          if (n == null) valid = false;
          month = n ?? 1;
        case 'MMM':
          final n = _months[v.toLowerCase()];
          if (n == null) valid = false;
          month = n ?? 1;
        case 'MM':
          month = int.parse(v);
        case 'dd' || 'D':
          day = int.parse(v);
        case 'HH':
          hour = int.parse(v);
        case 'hh':
          hour12 = int.parse(v);
        case 'AMPM':
          meridiem = v.toUpperCase();
        case 'mm':
          minute = int.parse(v);
        case 'ss':
          second = int.parse(v);
      }
    }
    if (hour12 != null) {
      // 12-hour clock: 12 AM is 00:xx, 12 PM is 12:xx.
      if (meridiem == null || hour12 < 1 || hour12 > 12) continue;
      hour = hour12 % 12 + (meridiem == 'PM' ? 12 : 0);
    }
    if (!valid || month < 1 || month > 12 || day < 1 || hour > 23 || minute > 59 || second > 59) {
      continue;
    }
    final dt = DateTime.utc(year, month, day, hour, minute, second);
    if (dt.month != month || dt.day != day) continue; // 31 Feb rolled over
    yield dt.millisecondsSinceEpoch - utcOffsetMinutes * 60 * 1000;
  }
}
