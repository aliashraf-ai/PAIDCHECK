/// ML Kit Text Recognition (Latin, bundled model) behind [OcrEngine]
/// (PRD §4, §8.2). On-device only: no model download, no network.
library;

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

import 'ocr_engine.dart';

class MlKitOcrEngine implements OcrEngine {
  const MlKitOcrEngine();

  /// ML Kit reads encoded images from a file, so the bytes are written to a
  /// randomly named temporary file for the duration of the call and deleted
  /// in `finally`, success or not. The image is never kept (PRD §8.1).
  @override
  Future<List<OcrLine>> recogniseLines(Uint8List imageBytes) async {
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}${Platform.pathSeparator}pc_${Random.secure().nextInt(1 << 31)}.img',
    );
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      await file.writeAsBytes(imageBytes, flush: true);
      final result = await recognizer.processImage(InputImage.fromFilePath(file.path));
      return [
        for (final block in result.blocks)
          for (final line in block.lines)
            OcrLine(
              line.text,
              left: line.boundingBox.left,
              top: line.boundingBox.top,
              right: line.boundingBox.right,
              bottom: line.boundingBox.bottom,
            ),
      ];
    } finally {
      await recognizer.close();
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {
        // Best effort; the file name is random and holds only an image.
      }
    }
  }
}
