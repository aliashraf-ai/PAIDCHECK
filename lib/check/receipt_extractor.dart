/// Receipt field extractor (PRD §8.3): OCR lines in, `ReceiptFields` out.
///
/// Rules-driven and conservative. Every field is nullable and is left null
/// rather than guessed: when a field has more than one different candidate
/// it is dropped and flagged in [ReceiptExtraction.ambiguous]. The OCR text
/// is only ever a local variable here; nothing of it is kept.
library;

import '../core/models/models.dart';
import '../core/money.dart';
import '../core/names.dart';
import 'receipt_rules.dart';
import 'receipt_time.dart';

enum ReceiptField { network, tid, amount, payerName, payerDigits, time }

/// What was read from one screenshot.
class ReceiptExtraction {
  final ReceiptFields fields;

  /// Fields that had more than one different value and were therefore left
  /// out. A TID in here means "Couldn't read the transaction ID clearly".
  final Set<ReceiptField> ambiguous;

  /// OCR itself failed; nothing was read.
  final bool ocrFailed;

  const ReceiptExtraction({
    required this.fields,
    this.ambiguous = const {},
    this.ocrFailed = false,
  });

  const ReceiptExtraction.failed()
      : fields = const ReceiptFields(),
        ambiguous = const {},
        ocrFailed = true;

  bool get tidUnclear => ambiguous.contains(ReceiptField.tid);

  /// Fast path (PRD §8.4): the amount and either the TID or the payer name
  /// were each read as one unambiguous value, so the verdict can be shown
  /// without the review form.
  bool get fastPath =>
      !ocrFailed &&
      fields.amountPaisa != null &&
      (fields.tid != null || fields.payerName != null);

  @override
  String toString() => 'ReceiptExtraction(redacted)';
}

class ReceiptExtractor {
  final ReceiptRules _rules;

  /// Offset of the device's local time from UTC, used to turn the time printed
  /// on the screenshot into UTC. Pakistan has no daylight saving: +05:00.
  final int utcOffsetMinutes;

  const ReceiptExtractor(this._rules, {this.utcOffsetMinutes = 300});

  /// Convenience for a single block of OCR text.
  ReceiptExtraction extractText(String ocrText) => extract(ocrText.split(RegExp(r'\r?\n')));

  ReceiptExtraction extract(List<String> rawLines) {
    final lines = rawLines.map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final ambiguous = <ReceiptField>{};

    final (network, rules, networkAmbiguous) = _detectNetwork(lines);
    if (networkAmbiguous) ambiguous.add(ReceiptField.network);

    final labels = _Labels(rules);
    final reader = _Reader(lines, labels);

    String? one(ReceiptField f, Set<String> values) {
      if (values.length > 1) ambiguous.add(f);
      return values.length == 1 ? values.single : null;
    }

    final tid = one(ReceiptField.tid, {
      for (final v in reader.valuesAfter(labels.tid))
        ..._tidsIn(v, rules).map(normaliseTid).whereType<String>(),
    });

    final amounts = <int>{
      for (final v in reader.valuesAfter(labels.amount)) ..._amountsIn(v),
    };
    if (amounts.length > 1) ambiguous.add(ReceiptField.amount);

    final name = one(ReceiptField.payerName, {
      for (final v in reader.valuesAfter(labels.payerName))
        if (RegExp(r'[A-Za-z]').hasMatch(v)) normaliseName(v)!,
    });

    final digits = one(ReceiptField.payerDigits, {
      for (final v in reader.valuesAfter(labels.payerDigits)) ..._digitsIn(v),
    });

    final times = <int>{
      for (final l in lines)
        if (!reader.isIgnored(l))
          for (final f in labels.dateFormats)
            ...parseReceiptTimes(l, f, utcOffsetMinutes),
    };
    if (times.length > 1) ambiguous.add(ReceiptField.time);

    return ReceiptExtraction(
      fields: ReceiptFields(
        network: network,
        tid: tid,
        amountPaisa: amounts.length == 1 ? amounts.single : null,
        payerName: name,
        payerDigits: digits,
        receiptTime: times.length == 1 ? times.single : null,
      ),
      ambiguous: ambiguous,
    );
  }

  /// The network whose keywords appear, if exactly one does. With none or
  /// several, the union of every network's labels is used instead.
  (PaymentNetwork?, List<NetworkRules>, bool) _detectNetwork(List<String> lines) {
    final hits = <NetworkRules>[
      for (final r in _rules.networks)
        if (r.detectionKeywords.any((k) => lines.any((l) => l.toLowerCase().contains(k.toLowerCase()))))
          r,
    ];
    final nets = hits.map((r) => r.network).toSet();
    if (nets.length == 1) return (nets.single, hits, false);
    return (null, _rules.networks, nets.length > 1);
  }

  Iterable<String> _tidsIn(String value, List<NetworkRules> rules) sync* {
    final custom = rules.map((r) => r.tidPattern).whereType<RegExp>().toList();
    for (final token in value.split(RegExp(r'\s+'))) {
      final t = token.replaceAll(RegExp(r'^[^A-Za-z0-9]+|[^A-Za-z0-9]+$'), '');
      if (t.isEmpty) continue;
      final ok = custom.isNotEmpty
          ? custom.any((p) => p.hasMatch(t))
          : RegExp(r'^[A-Za-z0-9\-]{6,}$').hasMatch(t) && RegExp(r'\d').hasMatch(t);
      if (ok) yield t;
    }
  }

  Iterable<int> _amountsIn(String value) sync* {
    for (final m in RegExp(r'\d[\d,]*(?:\.\d{1,2})?').allMatches(value)) {
      final paisa = parseAmountToPaisa(m.group(0));
      if (paisa != null && paisa > 0) yield paisa;
    }
  }

  Iterable<String> _digitsIn(String value) sync* {
    for (final m in RegExp(r'[\d*•][\d*•\- ]{3,}').allMatches(value)) {
      yield m.group(0)!.trim();
    }
  }
}

/// The label sets in play: one network's, or every network's.
class _Labels {
  final List<String> tid;
  final List<String> amount;
  final List<String> payerName;
  final List<String> payerDigits;
  final List<String> dateFormats;

  _Labels(List<NetworkRules> rules)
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
class _Reader {
  final List<String> lines;
  final _Labels labels;

  _Reader(this.lines, this.labels);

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

  /// Text following any of [wanted] labels: the rest of the line, or the
  /// next line when the label ends its line and that line is not itself a
  /// label line. Lines mentioning a balance are skipped entirely.
  Iterable<String> valuesAfter(List<String> wanted) sync* {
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
            !isIgnored(lines[i + 1])) {
          yield lines[i + 1];
        }
      }
    }
  }
}
