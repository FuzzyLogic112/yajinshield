import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

import 'media_validator.dart';

class ImageProcessRequest {
  const ImageProcessRequest({
    required this.bytes,
    required this.formatName,
    this.maxEdge = 1600,
    this.targetBytes = MediaValidator.targetPhotoBytes,
  });

  final Uint8List bytes;
  final String formatName;
  final int maxEdge;
  final int targetBytes;
}

class ProcessedImageResult {
  const ProcessedImageResult({
    required this.bytes,
    required this.mimeType,
    required this.format,
    required this.width,
    required this.height,
    required this.originalBytes,
    required this.wasTranscoded,
    required this.wasResized,
    required this.exifStripped,
    this.qualityUsed,
    this.notes = const [],
  });

  final Uint8List bytes;
  final String mimeType;
  final DetectedImageFormat format;
  final int width;
  final int height;
  final int originalBytes;
  final bool wasTranscoded;
  final bool wasResized;
  final bool exifStripped;
  final int? qualityUsed;
  final List<String> notes;

  int get compressedBytes => bytes.length;
}

/// Top-level function executed via [compute] isolate on native platforms
/// (and safely on the main JS event loop on Web).
ProcessedImageResult _processImageTask(ImageProcessRequest request) {
  final sourceFormat = DetectedImageFormat.values.firstWhere(
    (f) => f.name == request.formatName,
    orElse: () => DetectedImageFormat.unknown,
  );
  final originalBytes = request.bytes.length;

  final img.Image? decoded = img.decodeImage(request.bytes);
  if (decoded == null) {
    throw const FormatException('无法解码该图片数据，文件可能已损坏或格式受限。');
  }

  // 1. Permanently bake EXIF orientation so portrait photos stay upright in PDFs & Web.
  final img.Image upright = img.bakeOrientation(decoded);
  final bool orientationChanged =
      upright.width != decoded.width || upright.height != decoded.height;

  // 2. Cap longest edge to maxEdge (default 1600px).
  final int longest =
      upright.width >= upright.height ? upright.width : upright.height;
  final bool needsResize = longest > request.maxEdge;
  img.Image working = needsResize
      ? (upright.width >= upright.height
          ? img.copyResize(
              upright,
              width: request.maxEdge,
              interpolation: img.Interpolation.average,
            )
          : img.copyResize(
              upright,
              height: request.maxEdge,
              interpolation: img.Interpolation.average,
            ))
      : upright;

  // Keep small transparent PNGs as PNG to preserve alpha if already within target size.
  if (sourceFormat == DetectedImageFormat.png &&
      !needsResize &&
      originalBytes <= request.targetBytes &&
      working.hasAlpha) {
    final encodedPng = Uint8List.fromList(img.encodePng(working, level: 6));
    if (encodedPng.length <= request.targetBytes) {
      return ProcessedImageResult(
        bytes: encodedPng,
        mimeType: 'image/png',
        format: DetectedImageFormat.png,
        width: working.width,
        height: working.height,
        originalBytes: originalBytes,
        wasTranscoded: false,
        wasResized: false,
        exifStripped: true,
        notes: const ['已保留透明 PNG 并清除冗余元数据'],
      );
    }
  }

  // Flatten alpha onto crisp white background before JPEG encoding (prevents black box in PDF).
  img.Image rgb = working;
  if (rgb.hasAlpha) {
    final canvas = img.Image(width: rgb.width, height: rgb.height, numChannels: 3);
    img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(canvas, rgb);
    rgb = canvas;
  }

  // 3. Adaptive JPEG compression ladder (fresh encode strips all EXIF/GPS metadata).
  int quality = 80;
  Uint8List outBytes = Uint8List.fromList(img.encodeJpg(rgb, quality: quality));
  bool resizedExtra = false;

  if (outBytes.length > request.targetBytes) {
    quality = 65;
    outBytes = Uint8List.fromList(img.encodeJpg(rgb, quality: quality));
  }

  if (outBytes.length > request.targetBytes &&
      (rgb.width > 1280 || rgb.height > 1280)) {
    resizedExtra = true;
    final img.Image smaller = rgb.width >= rgb.height
        ? img.copyResize(rgb, width: 1280, interpolation: img.Interpolation.average)
        : img.copyResize(rgb, height: 1280, interpolation: img.Interpolation.average);
    quality = 60;
    outBytes = Uint8List.fromList(img.encodeJpg(smaller, quality: quality));
    rgb = smaller;
  }

  final notes = <String>[];
  final wasTranscoded = sourceFormat != DetectedImageFormat.jpeg;
  if (wasTranscoded) {
    notes.add('已自动将 ${sourceFormat.label} 转为标准 JPEG');
  }
  if (needsResize || resizedExtra) {
    notes.add('已缩放至 ${rgb.width}×${rgb.height}');
  }
  if (orientationChanged) {
    notes.add('已自动修正 EXIF 拍摄方向');
  }
  final origKb = (originalBytes / 1024).round();
  final newKb = (outBytes.length / 1024).round();
  if (outBytes.length < originalBytes * 0.9) {
    notes.add('体积优化：${origKb} KB → ${newKb} KB');
  }

  return ProcessedImageResult(
    bytes: outBytes,
    mimeType: 'image/jpeg',
    format: DetectedImageFormat.jpeg,
    width: rgb.width,
    height: rgb.height,
    originalBytes: originalBytes,
    wasTranscoded: wasTranscoded,
    wasResized: needsResize || resizedExtra,
    exifStripped: true,
    qualityUsed: quality,
    notes: notes,
  );
}

/// Pure-Dart cross-platform image processor:
/// - Auto-bakes EXIF orientation
/// - Strips EXIF/GPS metadata on re-encode
/// - Transcodes WebP, GIF (first frame), BMP, TIFF, and large PNG to standard JPEG
/// - Adaptively compresses to <= 1600px / target <= 350 KB
abstract final class ImageProcessor {
  /// Synchronous helper useful in unit tests or inside isolates.
  static ProcessedImageResult processSync({
    required Uint8List bytes,
    required DetectedImageFormat format,
    int maxEdge = 1600,
    int targetBytes = MediaValidator.targetPhotoBytes,
  }) {
    return _processImageTask(
      ImageProcessRequest(
        bytes: bytes,
        formatName: format.name,
        maxEdge: maxEdge,
        targetBytes: targetBytes,
      ),
    );
  }

  /// Runs processing in a background isolate on native platforms (safe fallback on Web).
  static Future<ProcessedImageResult> process({
    required Uint8List bytes,
    required DetectedImageFormat format,
    int maxEdge = 1600,
    int targetBytes = MediaValidator.targetPhotoBytes,
  }) {
    return compute(
      _processImageTask,
      ImageProcessRequest(
        bytes: bytes,
        formatName: format.name,
        maxEdge: maxEdge,
        targetBytes: targetBytes,
      ),
    );
  }
}
