/// Parses the date/time printed on a receipt using the rule file's format
/// strings (PRD §8.3 `date_formats`). Pure, no `intl`.
///
/// Supported tokens: `yyyy`, `MMM` (Jan..Dec), `MM`, `dd`, `HH`, `mm`, `ss`.
/// Everything else in the format is matched literally.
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

final _cache = <String, _Compiled>{};

_Compiled _compile(String format) => _cache.putIfAbsent(format, () {
      final tokens = <String>[];
      final buf = StringBuffer();
      var i = 0;
      while (i < format.length) {
        String? token;
        for (final t in const ['yyyy', 'MMM', 'MM', 'dd', 'HH', 'mm', 'ss']) {
          if (format.startsWith(t, i)) {
            token = t;
            break;
          }
        }
        if (token == null) {
          buf.write(RegExp.escape(format[i]));
          i++;
          continue;
        }
        tokens.add(token);
        buf.write(switch (token) {
          'yyyy' => r'(\d{4})',
          'MMM' => r'([A-Za-z]{3})',
          _ => r'(\d{2})',
        });
        i += token.length;
      }
      return _Compiled(
        RegExp('(?<!\\d)$buf(?!\\d)', caseSensitive: false),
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
    for (var i = 0; i < c.tokens.length; i++) {
      final v = m.group(i + 1)!;
      switch (c.tokens[i]) {
        case 'yyyy':
          year = int.parse(v);
        case 'MMM':
          final n = _months[v.toLowerCase()];
          if (n == null) valid = false;
          month = n ?? 1;
        case 'MM':
          month = int.parse(v);
        case 'dd':
          day = int.parse(v);
        case 'HH':
          hour = int.parse(v);
        case 'mm':
          minute = int.parse(v);
        case 'ss':
          second = int.parse(v);
      }
    }
    if (!valid || month < 1 || month > 12 || day < 1 || hour > 23 || minute > 59 || second > 59) {
      continue;
    }
    final dt = DateTime.utc(year, month, day, hour, minute, second);
    if (dt.month != month || dt.day != day) continue; // 31 Feb rolled over
    yield dt.millisecondsSinceEpoch - utcOffsetMinutes * 60 * 1000;
  }
}
