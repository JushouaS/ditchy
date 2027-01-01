import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/utils/image_downscaler.dart';

/// Abstraction for strictly on-device Latin-script OCR.
abstract class OcrEngine {
  /// Runs OCR on a local image file, downscaling to max 1024px width first.
  Future<String> recognizeFromFilePath(String filePath);

  /// Runs OCR on raw image bytes (e.g., locally cached 1024px iCloud thumbnail).
  Future<String> recognizeFromBytes(Uint8List bytes);

  Future<void> dispose();
}

/// Google ML Kit Latin-only on-device OCR engine with 1024px downscaling and
/// guaranteed temporary file cleanup.
class MlKitLatinOcrEngine implements OcrEngine {
  MlKitLatinOcrEngine({TextRecognizer? recognizer, ImageDownscaler? downscaler})
    : _recognizer =
          recognizer ?? TextRecognizer(script: TextRecognitionScript.latin),
      _downscaler = downscaler ?? const ImageDownscaler();

  final TextRecognizer _recognizer;
  final ImageDownscaler _downscaler;
  int _tempCounter = 0;

  @override
  Future<String> recognizeFromFilePath(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('Screenshot file not found', filePath);
    }

    final rawBytes = await file.readAsBytes();
    final downscaled = await _downscaler.downscaleAsync(rawBytes);

    // If image couldn't be decoded by pure-Dart codec (e.g. HEIC on iOS),
    // fall back to passing the local file directly to native ML Kit which
    // natively supports HEIC on iOS.
    if (downscaled == null) {
      final recognized = await _recognizer.processImage(
        InputImage.fromFilePath(filePath),
      );
      return recognized.text;
    }

    // If already <= 1024px width, still run via clean downscaled JPEG or original.
    if (!downscaled.wasResized) {
      final recognized = await _recognizer.processImage(
        InputImage.fromFilePath(filePath),
      );
      return recognized.text;
    }

    return _recognizeTempBytes(downscaled.bytes);
  }

  @override
  Future<String> recognizeFromBytes(Uint8List bytes) async {
    if (bytes.isEmpty) {
      return '';
    }
    final downscaled = await _downscaler.downscaleAsync(bytes);
    final payload = downscaled?.bytes ?? bytes;
    return _recognizeTempBytes(payload);
  }

  Future<String> _recognizeTempBytes(Uint8List bytes) async {
    final tempDir = await getTemporaryDirectory();
    final id = '${DateTime.now().microsecondsSinceEpoch}_${_tempCounter++}';
    final tempFile = File(p.join(tempDir.path, 'ditchy_ocr_$id.jpg'));
    try {
      await tempFile.writeAsBytes(bytes, flush: true);
      final recognized = await _recognizer.processImage(
        InputImage.fromFilePath(tempFile.path),
      );
      return recognized.text;
    } finally {
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
        } on FileSystemException {
          // Best-effort cleanup of OS temp directory.
        }
      }
    }
  }

  @override
  Future<void> dispose() => _recognizer.close();
}
