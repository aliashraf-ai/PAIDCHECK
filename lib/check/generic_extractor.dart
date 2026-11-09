/// Generic extractor: amount, TID, sender name, masked account digits and network
/// from free text, for when no verified rule matches (notifications) and for
/// receipts. Specific verified rules always win; this only fills what they left.
///
/// The vocabulary (direction words, labels, stop words, date formats) is data in
/// `assets/rules/generic_rules.json`, shared with the Kotlin twin
/// (`GenericExtractor.kt`). Both run the same fixtures. Pure Dart.
///
/// Never guess: a field with no match, or with two different matches, is null.
/// The raw text is only a local variable; nothing here stores or logs it.
library;

import 'receipt_time.dart';

/// The shared vocabulary, parsed from decoded `generic_rules.json`.
class GenericRules {
  final List<String> incomingWords;
  final List<String> incomingPhrases;
  final List<String> nameBeforePhrases;
  final List<String> rejectWords;
  final List<String> rejectPhrases;
  final List<String> tidLabels;
  final List<String> nameLabels;
  final List<String> nameStopWords;
  final List<String> networks;
  final List<String> dateFormats;

  const GenericRules({
    required this.incomingWords,
    required this.incomingPhrases,
    required this.nameBeforePhrases,
    required this.rejectWords,
    required this.rejectPhrases,
    required this.tidLabels,
    required this.nameLabels,
    required this.nameStopWords,
    required this.networks,
    required this.dateFormats,
  });

  factory GenericRules.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) => (json[key] as List?)?.whereType<String>().toList() ?? const [];
    return GenericRules(
      incomingWords: list('incoming_words'),
      incomingPhrases: list('incoming_phrases'),
      nameBeforePhrases: list('name_before_phrases'),
      rejectWords: list('reject_words'),
      rejectPhrases: list('reject_phrases'),
      tidLabels: list('tid_labels'),
      nameLabels: list('name_labels'),
      nameStopWords: list('name_stop_words'),
      networks: list('networks'),
      dateFormats: list('date_formats'),
    );
  }
}

/// What was read. Every field is null when absent or ambiguous.
class GenericFields {
  final String? amountRaw;
  final String? transactionId;
  final String? senderName;

  /// The digits after a masked account (`AC ***1234`), never the owner's own account.
  final String? senderDigits;

  /// `raast` or `ibft` when the text names the rail; null means "the app's own network".
  final String? network;

  const GenericFields({this.amountRaw, this.transactionId, this.senderName, this.senderDigits, this.network});

  @override
  String toString() => 'GenericFields(redacted)';
}

class GenericExtractor {
  final GenericRules rules;

  GenericExtractor(this.rules)
    : _incoming = _words(rules.incomingWords),
      _incomingPhrase = _phrases(rules.incomingPhrases),
      _nameBefore = _phrases(rules.nameBeforePhrases),
      _reject = _words(rules.rejectWords),
      _rejectPhrase = _phrases(rules.rejectPhrases),
      _tid = _labelled(rules.tidLabels, tail: r'\s*[:#\-]?\s*([A-Za-z0-9]{6,40})(?![A-Za-z0-9])'),
      _nameLabel = _labelled(rules.nameLabels, tail: r'\s*[:\-]?\s*'),
      _stops = {for (final w in rules.nameStopWords) w.toLowerCase()};

  final RegExp _incoming;
  final RegExp _incomingPhrase;
  final RegExp _nameBefore;
  final RegExp _reject;
  final RegExp _rejectPhrase;
  final RegExp _tid;
  final RegExp _nameLabel;
  final Set<String> _stops;

  static final _amount = RegExp(r'(?:\bRs\.?|\bPKR\b|₨)\s*(\d[\d,]*(?:\.\d{1,2})?)', caseSensitive: false);
  static final _mask = RegExp(r'[*•]{2,}\s*(\d{3,})(?!\d)');
  static final _nameWord = RegExp(r"^[A-Z][A-Za-z]*(?:['\-][A-Za-z]+)*$");
  static final _trailingPunct = RegExp(r'[.,;:!?)]+$');
  static final _fromOrSender = RegExp(r'\b(?:from|sender)\b', caseSensitive: false);
  static final _noMatch = RegExp(r'(?!)');

  /// The formats a receipt's date and time may be printed in.
  List<String> get dateFormats => rules.dateFormats;

  /// Every valid date/time in [line] under the generic formats, as UTC epoch ms.
  Iterable<int> timesIn(String line, int utcOffsetMinutes) sync* {
    for (final f in rules.dateFormats) {
      yield* parseReceiptTimes(line, f, utcOffsetMinutes);
    }
  }

  /// Phrase-based: incoming only if there is an incoming phrase (received, credited, got, deposited,
  /// "X sent you") and no outgoing phrase ("sent to", "you sent", "paid to", debited, "transferred to"), no OTP or bill and no balance
  /// statement ("balance is", "available balance"). A message that only mentions "balance" is not a
  /// balance statement. The name and the amount may come in either order.
  bool isIncoming(String text) =>
      (_incoming.hasMatch(text) || _incomingPhrase.hasMatch(text)) &&
      !_reject.hasMatch(text) &&
      !_rejectPhrase.hasMatch(text);

  /// A notification credit: incoming, with an amount and at least a name or a
  /// TID (an amount alone, like a cashback promo, is not a payment to record).
  GenericFields? credit(String text) {
    if (!isIncoming(text)) return null;
    final f = fields(text);
    if (f.amountRaw == null || (f.senderName == null && f.transactionId == null)) return null;
    return f;
  }

  /// Each field on its own, with no direction check (a receipt is the buyer's
  /// own outgoing payment, so "sent" is normal there).
  GenericFields fields(String text) => GenericFields(
    amountRaw: _amountOf(text),
    transactionId: _tidOf(text),
    senderName: _nameOf(text),
    senderDigits: _digitsOf(text),
    network: _networkOf(text),
  );

  // ───────── amount ─────────

  String? _amountOf(String text) {
    final seen = <String, String>{};
    for (final m in _amount.allMatches(text)) {
      final raw = m.group(1)!.replaceFirst(RegExp(r',+$'), '');
      seen.putIfAbsent(_canonical(raw), () => raw);
    }
    return seen.length == 1 ? seen.values.single : null;
  }

  /// `5`, `5.0` and `5.00` are one amount.
  static String _canonical(String raw) {
    var s = raw.replaceAll(',', '');
    if (s.contains('.')) s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    return s;
  }

  // ───────── TID ─────────

  /// Only after a label, 6-40 letters/digits with at least one digit (a plain
  /// word after "Ref" is not an ID).
  String? _tidOf(String text) {
    final seen = <String, String>{};
    for (final m in _tid.allMatches(text)) {
      final t = m.group(1)!;
      if (RegExp(r'\d').hasMatch(t)) seen.putIfAbsent(t.toUpperCase(), () => t);
    }
    return seen.length == 1 ? seen.values.single : null;
  }

  // ───────── name ─────────

  String? _nameOf(String text) {
    final seen = <String, String>{};
    // "X sent you Rs 2": the name is the capitalised words just before the phrase. Read first, so a
    // label word inside such a name ("Test Sender Name") is part of the name, not a label.
    var spans = <(int, int)>[];
    for (final m in _nameBefore.allMatches(text)) {
      final before = _nameEndingAt(text.substring(0, m.start));
      if (before == null) continue;
      seen.putIfAbsent(before.$1.toLowerCase(), () => before.$1);
      spans.add((before.$2, m.start));
    }
    var consumed = 0; // a label word inside a name already read is part of the name
    for (final m in _nameLabel.allMatches(text)) {
      if (m.start < consumed || spans.any((s) => m.start >= s.$1 && m.start < s.$2)) continue;
      final read = _nameAfter(text.substring(m.end));
      if (read == null) continue;
      seen.putIfAbsent(read.$1.toLowerCase(), () => read.$1);
      consumed = m.end + read.$2;
    }
    return seen.length == 1 ? seen.values.single : null;
  }

  /// The capitalised words that end [head], read backwards, and where they start. Stops at
  /// punctuation, a digit, a stop word, the start of the line, or any word that is not capitalised.
  (String, int)? _nameEndingAt(String head) {
    final tokens = RegExp(r'\S+').allMatches(head).toList();
    final words = <String>[];
    var next = head.length;
    for (var i = tokens.length - 1; i >= 0 && words.length < 6; i--) {
      final token = tokens[i].group(0)!;
      if (head.substring(tokens[i].end, next).contains('\n')) break;
      if (!_nameWord.hasMatch(token) || _stops.contains(token.toLowerCase())) break;
      words.insert(0, token);
      next = tokens[i].start;
    }
    return words.isEmpty ? null : (words.join(' '), next);
  }

  /// Capitalised words only. Stops at a digit, AC, Rs, other stop words,
  /// punctuation (the word before it still counts) or "in your". Returns the
  /// name and how many characters of [rest] it used.
  (String, int)? _nameAfter(String rest) {
    // A name ends with its line (a receipt's next line is another field).
    final lineEnd = rest.indexOf('\n');
    final tokens = RegExp(r'\S+').allMatches(lineEnd < 0 ? rest : rest.substring(0, lineEnd)).toList();
    final words = <String>[];
    var end = 0;
    for (var i = 0; i < tokens.length && words.length < 6; i++) {
      final token = tokens[i].group(0)!;
      final core = token.replaceFirst(_trailingPunct, '');
      if (!_nameWord.hasMatch(core) || _stops.contains(core.toLowerCase())) break;
      if (core.toLowerCase() == 'in' &&
          i + 1 < tokens.length &&
          tokens[i + 1].group(0)!.toLowerCase().startsWith('your')) {
        break;
      }
      words.add(core);
      end = tokens[i].start + core.length;
      if (core != token) break; // punctuation ended the name
    }
    return words.isEmpty ? null : (words.join(' '), end);
  }

  // ───────── masked account digits ─────────

  /// `AC ***1234` or `••••1234`. A mask in the owner's own part of the text
  /// ("in your ... Account ***4321") is skipped unless "from" or "sender" follows
  /// the "your".
  String? _digitsOf(String text) {
    final seen = <String>{};
    for (final m in _mask.allMatches(text)) {
      final before = text.substring(m.start < 40 ? 0 : m.start - 40, m.start);
      final your = before.lastIndexOf(RegExp(r'\byour\b', caseSensitive: false));
      final own = your >= 0 && !_fromOrSender.hasMatch(before.substring(your));
      if (!own) seen.add(m.group(1)!);
    }
    return seen.length == 1 ? seen.single : null;
  }

  // ───────── network ─────────

  String? _networkOf(String text) {
    for (final n in rules.networks) {
      if (RegExp(r'\b' + RegExp.escape(n) + r'\b', caseSensitive: false).hasMatch(text)) {
        return n.toLowerCase();
      }
    }
    return null;
  }

  // ───────── regex building from the vocabulary ─────────

  static RegExp _words(List<String> words) =>
      words.isEmpty ? _noMatch : RegExp(r'\b(?:' + words.map(RegExp.escape).join('|') + r')\b', caseSensitive: false);

  static RegExp _phrases(List<String> phrases) => phrases.isEmpty
      ? _noMatch
      : RegExp(
          r'\b(?:' + phrases.map((p) => p.split(RegExp(r'\s+')).map(RegExp.escape).join(r'\s+')).join('|') + r')\b',
          caseSensitive: false,
        );

  /// `Trx. ID` becomes `Trx\.?\s*ID`: spaces are optional, dots are optional.
  static String _labelPattern(String label) {
    final b = StringBuffer();
    for (final ch in label.split('')) {
      if (ch == ' ') {
        b.write(r'\s*');
      } else if (ch == '.') {
        b.write(r'\.?');
      } else {
        b.write(RegExp.escape(ch));
      }
    }
    return b.toString();
  }

  static RegExp _labelled(List<String> labels, {required String tail}) {
    if (labels.isEmpty) return _noMatch;
    final sorted = [...labels]..sort((a, b) => b.length.compareTo(a.length));
    return RegExp(r'\b(?:' + sorted.map(_labelPattern).join('|') + r')\b' + tail, caseSensitive: false);
  }
}
