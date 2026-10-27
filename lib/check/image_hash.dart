/// SHA-256 of the shared image bytes: the only thing kept of a screenshot
/// (PRD §6.2 `image_sha256`, §8.1). Pure Dart.
library;

import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Lowercase hex digest of [bytes].
Future<String> imageSha256(Uint8List bytes) async {
  final hash = await Sha256().hash(bytes);
  return hash.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
