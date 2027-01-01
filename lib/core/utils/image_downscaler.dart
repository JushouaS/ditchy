import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Output of [ImageDownscaler] with resulting dimensions and JPEG bytes.
class DownscaledImage {
  const DownscaledImage({
    required this.bytes,
    required this.width,
    required this.height,
    required this.wasResized,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final bool wasResized;
}

/// Memory-safe on-device image downscaler that caps image width at
/// [defaultMaxWidth] (1024px) before passing pixels to ML Kit OCR.
class ImageDownscaler {
  const ImageDownscaler({
    this.maxWidth = defaultMaxWidth,
    this.jpegQuality = 85,
  }) : assert(maxWidth > 0, 'maxWidth must be positive');

  static const int defaultMaxWidth = 1024;

  final int maxWidth;
  final int jpegQuality;

  /// Synchronous downscaler (suitable for direct unit tests or background isolates).
  DownscaledImage? downscaleSync(Uint8List sourceBytes) {
    return _downscaleInternal(sourceBytes, maxWidth, jpegQuality);
  }

  /// Offloads image decoding and resizing onto a short-lived worker isolate so
  /// high-resolution screenshots never drop frames on the UI thread.
  Future<DownscaledImage?> downscaleAsync(Uint8List sourceBytes) {
    final targetWidth = maxWidth;
    final quality = jpegQuality;
    return Isolate.run(
      () => _downscaleInternal(sourceBytes, targetWidth, quality),
    );
  }
}

DownscaledImage? _downscaleInternal(
  Uint8List sourceBytes,
  int maxWidth,
  int jpegQuality,
) {
  if (sourceBytes.isEmpty) {
    return null;
  }

  final decoded = img.decodeImage(sourceBytes);
  if (decoded == null) {
    return null;
  }

  final needsResize = decoded.width > maxWidth;
  final processed = needsResize
      ? img.copyResize(
          decoded,
          width: maxWidth,
          interpolation: img.Interpolation.average,
        )
      : decoded;

  final encoded = Uint8List.fromList(
    img.encodeJpg(processed, quality: jpegQuality),
  );

  return DownscaledImage(
    bytes: encoded,
    width: processed.width,
    height: processed.height,
    wasResized: needsResize,
  );
}
