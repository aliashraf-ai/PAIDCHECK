/// Reading helpers for the receipt extractor: the label sets in play, and the
/// finder of "label: value" pairs (one line or across two) and bare name lines.
library;

import '../core/names.dart';
import 'receipt_rules.dart';

/// The label sets in play: one network's, or every network's.
class ReceiptLabels {
  final List<String> tid;
  final List<String> amount;
  final List<String> payerName;
  final List<String> payerDigits;
  final List<String> dateFormats;

  ReceiptLabels(List<NetworkRules> rules)
      : tid = _union(rules, (r) => r.tidLabels),
        amount = _union(rules, (r) => r.amountLabels),
        payerName = _union(rules, (r) => r.payerNameLabels),
        payerDigits = _union(rules, (r) => r.payerDigitsLabels),
        dateFormats = _union(rules, (r) => r.dateFormats);

  static List<String> _union(List<NetworkRules> rules, List<String> Function(NetworkRules) pick) =>
      {for (final r in rules) ...pick(r)}.toList();

  List<String> get all => [...tid, ...amount, ...payerName, ...payerDigits];
}

/// Finds "label: value" pairs, on one line or across two.
class ReceiptReader {
  final List<String> lines;
  final ReceiptLabels labels;

  ReceiptReader(this.lines, this.labels);

  bool isIgnored(String line) {
    final l = line.toLowerCase();
    return ReceiptRules.ignoreKeywords.any(l.contains);
  }

  bool _isLabelLine(String line) =>
      line.contains(':') || labels.all.any((label) => _labelMatch(line, label) != null);

  RegExpMatch? _labelMatch(String line, String label) => RegExp(
        '(?<![A-Za-z0-9])${RegExp.escape(label)}(?![A-Za-z0-9])',
        caseSensitive: false,
      ).firstMatch(line);

  static final _currency = RegExp(r'(?<![A-Za-z])(?:rs|pkr|rupees?|₨)\.?(?![A-Za-z])', caseSensitive: false);

  /// A digit or a currency word: this line carries an amount (or an ID).
  bool showsAmount(String line) => RegExp(r'\d').hasMatch(line) || _currency.hasMatch(line);

  /// The person's name at the start of [value]: cut before the first token
  /// holding a digit, the first currency word, or a TID label. Null if no
  /// letters are left.
  String? nameIn(String value) {
    var cut = value.length;
    for (final m in RegExp(r'\S+').allMatches(value)) {
      if (RegExp(r'\d').hasMatch(m.group(0)!)) {
        cut = m.start;
        break;
      }
    }
    final cur = _currency.firstMatch(value);
    if (cur != null && cur.start < cut) cut = cur.start;
    for (final label in labels.tid) {
      final m = _labelMatch(value, label);
      if (m != null && m.start < cut) cut = m.start;
    }
    final name = value.substring(0, cut).replaceFirst(RegExp(r'[\s:\-–,(\[]+$'), '').trim();
    return RegExp(r'[A-Za-z]').hasMatch(name) ? name : null;
  }

  /// Words that mean a line is a heading or a label, not a person.
  static const _notNameWords = {
    'successful', 'success', 'transaction', 'transfer', 'payment', 'received', 'sent', 'amount',
    'rupees', 'date', 'time', 'completed', 'confirmed', 'status', 'details', 'paid', 'account',
    'mobile', 'wallet', 'bank', 'money', 'receipt', 'share', 'done', 'thank', 'you', 'to',
  };

  static final _nameShape = RegExp(r"^[A-Z][A-Za-z'.\-]+(?: [A-Z][A-Za-z'.\-]+){1,3}$");

  /// Standalone person-name lines within two lines of a line showing the
  /// amount: letters only, two to four capitalised words, and nothing that is
  /// a label, a network name or a common receipt word. More than one different
  /// answer means the caller drops it rather than guessing.
  Set<String> bareNamesNearAmount(List<String> networkKeywords) {
    bool isName(String line) {
      if (!_nameShape.hasMatch(line) || isIgnored(line)) return false;
      if (labels.all.any((l) => _labelMatch(line, l) != null)) return false;
      final lower = line.toLowerCase();
      if (networkKeywords.any((k) => lower.contains(k.toLowerCase()))) return false;
      return !lower.split(' ').any(_notNameWords.contains);
    }

    final found = <String>{};
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      final isAmountLine = !isIgnored(l) &&
          RegExp(r'\d').hasMatch(l) &&
          labels.amount.any((label) => _labelMatch(l, label) != null);
      if (!isAmountLine) continue;
      for (var j = i - 2; j <= i + 2; j++) {
        if (j == i || j < 0 || j >= lines.length || !isName(lines[j])) continue;
        final n = normaliseName(lines[j]);
        if (n != null) found.add(n);
      }
    }
    return found;
  }

  /// Text following any of [wanted] labels: the rest of the line, or the
  /// next line when the label ends its line and that line is not itself a
  /// label line. Lines mentioning a balance are skipped entirely.
  Iterable<String> valuesAfter(List<String> wanted, {bool Function(String)? nextLineOk}) sync* {
    for (var i = 0; i < lines.length; i++) {
      if (isIgnored(lines[i])) continue;
      for (final label in wanted) {
        final m = _labelMatch(lines[i], label);
        if (m == null) continue;
        final rest = lines[i].substring(m.end).replaceFirst(RegExp(r'^[\s:\-–=]+'), '');
        if (rest.isNotEmpty) {
          yield rest;
        } else if (i + 1 < lines.length &&
            !_isLabelLine(lines[i + 1]) &&
            !isIgnored(lines[i + 1]) &&
            (nextLineOk?.call(lines[i + 1]) ?? true)) {
          yield lines[i + 1];
        }
      }
    }
  }
}
