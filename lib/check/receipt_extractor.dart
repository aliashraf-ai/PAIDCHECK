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
import 'generic_extractor.dart';
import 'receipt_reader.dart';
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
      !ocrFailed && fields.amountPaisa != null && (fields.tid != null || fields.payerName != null);

  @override
  String toString() => 'ReceiptExtraction(redacted)';
}

class ReceiptExtractor {
  final ReceiptRules _rules;

  /// Offset of the device's local time from UTC, used to turn the time printed
  /// on the screenshot into UTC. Pakistan has no daylight saving: +05:00.
  final int utcOffsetMinutes;

  /// The generic fallback (PRD 8.3): fills what the specific, label-driven
  /// logic left empty. Null turns it off.
  final GenericExtractor? generic;

  const ReceiptExtractor(this._rules, {this.utcOffsetMinutes = 300, this.generic});

  /// Convenience for a single block of OCR text.
  ReceiptExtraction extractText(String ocrText) => extract(ocrText.split(RegExp(r'\r?\n')));

  ReceiptExtraction extract(List<String> rawLines) {
    final lines = rawLines.map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final ambiguous = <ReceiptField>{};

    final (network, rules, networkAmbiguous) = _detectNetwork(lines);
    if (networkAmbiguous) ambiguous.add(ReceiptField.network);

    final labels = ReceiptLabels(rules);
    final reader = ReceiptReader(lines, labels);

    String? one(ReceiptField f, Set<String> values) {
      if (values.length > 1) ambiguous.add(f);
      return values.length == 1 ? values.single : null;
    }

    final tid = one(ReceiptField.tid, {
      for (final v in reader.valuesAfter(labels.tid))
        ..._tidsIn(v, rules).map(normaliseTid).whereType<String>(),
    });

    final amounts = <int>{for (final v in reader.valuesAfter(labels.amount)) ..._amountsIn(v)};
    if (amounts.length > 1) ambiguous.add(ReceiptField.amount);

    // A name value stops at the first digit, currency word or TID label, and a
    // label's next line is never taken if it shows an amount.
    // A wallet or bank name ("Sent from NayaPay to JazzCash") is not a person.
    final networkWords = [
      for (final r in _rules.networks) ...r.detectionKeywords.map((k) => k.toLowerCase()),
    ];
    Set<String> namesAfter(List<String> wanted) => {
      for (final v in reader.valuesAfter(wanted, nextLineOk: (l) => !reader.showsAmount(l)))
        if (reader.nameIn(v) case final n?)
          if (!networkWords.any(n.toLowerCase().contains)) normaliseName(n)!,
    };
    // A name after the account-title label ("Source Acc. Title") is the paying account itself and wins
    // over a looser label ("From", "Sender") that reads something else.
    final primary = namesAfter(labels.payerNamePrimary);
    final labelled = primary.isNotEmpty ? primary : namesAfter(labels.payerName);
    // Sender-side labels only (see receipt_rules.json). A bare line, the header
    // name or a receiver-side label is never a payer name.
    final name = one(ReceiptField.payerName, labelled);

    final digits = one(ReceiptField.payerDigits, {
      for (final v in reader.valuesAfter(labels.payerDigits)) ..._digitsIn(v),
    });

    final times = <int>{
      for (final l in lines)
        if (!reader.isIgnored(l))
          for (final f in [...labels.dateFormats, ...?generic?.dateFormats])
            ...parseReceiptTimes(l, f, utcOffsetMinutes),
    };
    if (times.length > 1) ambiguous.add(ReceiptField.time);

    // The specific logic above wins. The generic extractor only fills a field it
    // left empty, never one it found ambiguous, and never a balance line.
    final g = generic?.fields(lines.where((l) => !reader.isIgnored(l)).join('\n'));
    bool open(ReceiptField f) => !ambiguous.contains(f);
    final genericAmount = amounts.isEmpty && open(ReceiptField.amount)
        ? parseAmountToPaisa(g?.amountRaw)
        : null;

    return ReceiptExtraction(
      fields: ReceiptFields(
        // Raast or IBFT named on the receipt: not one of the wallets, so unknown.
        network: g?.network != null ? null : network,
        tid: tid ?? (open(ReceiptField.tid) ? normaliseTid(g?.transactionId) : null),
        amountPaisa: amounts.length == 1
            ? amounts.single
            : (genericAmount != null && genericAmount > 0 ? genericAmount : null),
        payerName: name ?? (open(ReceiptField.payerName) ? normaliseName(g?.senderName) : null),
        payerDigits: digits ?? (open(ReceiptField.payerDigits) ? g?.senderDigits : null),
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
        if (r.detectionKeywords.any(
          (k) => lines.any((l) => l.toLowerCase().contains(k.toLowerCase())),
        ))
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
