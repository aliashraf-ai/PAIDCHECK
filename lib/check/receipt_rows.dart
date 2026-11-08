/// Rebuilds the rows of a receipt from OCR line boxes.
///
/// ML Kit reads a two-column receipt ("Amount Sent" | "Rs. 5") as every label
/// first, then every value. Pairing by position puts each label back with the
/// value on its own row ("Amount Sent: Rs. 5"), which is what the extractors
/// read. Single-column layouts have one cell per row and come back unchanged;
/// the extractor's label-then-next-line reading covers them.
library;

import 'ocr_engine.dart';

/// Text rows in reading order. Without boxes, the lines as given.
List<String> rebuildRows(List<OcrLine> lines) {
  if (!lines.any((l) => l.hasBox)) return [for (final l in lines) l.text];

  // Lines with no box keep their place at the end; they cannot be paired.
  final boxed = lines.where((l) => l.hasBox).toList()
    ..sort((a, b) => _centre(a).compareTo(_centre(b)));
  final loose = [
    for (final l in lines)
      if (!l.hasBox) l.text,
  ];

  final rows = <List<OcrLine>>[];
  for (final line in boxed) {
    List<OcrLine>? home;
    // Only the last few rows can share a line with this one.
    for (var i = rows.length - 1; i >= 0 && i >= rows.length - 3; i--) {
      if (rows[i].any((o) => _sameRow(o, line))) {
        home = rows[i];
        break;
      }
    }
    if (home == null) {
      rows.add([line]);
    } else {
      home.add(line);
    }
  }

  return [for (final row in rows) _join(row..sort((a, b) => a.left!.compareTo(b.left!))), ...loose];
}

double _centre(OcrLine l) => (l.top! + l.bottom!) / 2;

/// Same row when the boxes overlap vertically by at least half of the shorter.
bool _sameRow(OcrLine a, OcrLine b) {
  final overlap =
      (a.bottom! < b.bottom! ? a.bottom! : b.bottom!) - (a.top! > b.top! ? a.top! : b.top!);
  final shorter = (a.bottom! - a.top!) < (b.bottom! - b.top!)
      ? a.bottom! - a.top!
      : b.bottom! - b.top!;
  return overlap >= 0.5 * shorter;
}

final _digit = RegExp(r'\d');
final _endsWithLetter = RegExp(r'[A-Za-z]\s*$');

String _join(List<OcrLine> row) {
  if (row.length == 1) return row.single.text;
  if (row.length == 2) {
    final label = row[0].text.trim();
    // "Amount Sent" + "Rs. 5" is a label and its value; two values side by side
    // (or a label that already ends in a colon) are just joined.
    if (!_digit.hasMatch(label) && _endsWithLetter.hasMatch(label)) {
      return '$label: ${row[1].text.trim()}';
    }
  }
  return row.map((l) => l.text.trim()).join(' ');
}
