import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:yajinshield/services/image_processor.dart';
import 'package:yajinshield/services/media_validator.dart';

void main() {
  group('ImageProcessor cross-platform pipeline', () {
    test('resizes oversized image to <= 1600px long edge and encodes JPEG', () {
      final big = img.Image(width: 2400, height: 1800);
      img.fill(big, color: img.ColorRgb8(184, 93, 120));
      final rawPng = Uint8List.fromList(img.encodePng(big));

      final result = ImageProcessor.processSync(
        bytes: rawPng,
        format: DetectedImageFormat.png,
      );

      expect(result.format, DetectedImageFormat.jpeg);
      expect(result.mimeType, 'image/jpeg');
      expect(result.wasResized, isTrue);
      expect(result.width, 1600);
      expect(result.height, 1200);
      expect(MediaValidator.detectFormat(result.bytes), DetectedImageFormat.jpeg);
      expect(MediaValidator.isJpegIntact(result.bytes), isTrue);
    });

    test('transcodes BMP and GIF into PDF-safe JPEG', () {
      final src = img.Image(width: 320, height: 240);
      img.fill(src, color: img.ColorRgb8(45, 54, 68));

      final bmpBytes = Uint8List.fromList(img.encodeBmp(src));
      final bmpOut = ImageProcessor.processSync(
        bytes: bmpBytes,
        format: DetectedImageFormat.bmp,
      );
      expect(bmpOut.format, DetectedImageFormat.jpeg);
      expect(bmpOut.wasTranscoded, isTrue);
      expect(bmpOut.format.isPdfSafe, isTrue);

      final gifBytes = Uint8List.fromList(img.encodeGif(src));
      final gifOut = ImageProcessor.processSync(
        bytes: gifBytes,
        format: DetectedImageFormat.gif,
      );
      expect(gifOut.format, DetectedImageFormat.jpeg);
      expect(gifOut.wasTranscoded, isTrue);
      expect(gifOut.format.isPdfSafe, isTrue);
    });

    test('strips EXIF metadata on re-encode', () {
      final src = img.Image(width: 200, height: 150);
      img.fill(src, color: img.ColorRgb8(245, 237, 241));
      src.exif.imageIfd.orientation = 6;
      final jpgWithExif = Uint8List.fromList(img.encodeJpg(src, quality: 90));

      final out = ImageProcessor.processSync(
        bytes: jpgWithExif,
        format: DetectedImageFormat.jpeg,
      );

      expect(out.exifStripped, isTrue);
      // Fresh JPEG encode should not retain Orientation=6 tag
      expect(MediaValidator.extractJpegExifOrientation(out.bytes), isNot(6));
      // Dimensions should be swapped upright after baking orientation 6
      expect(out.width, 150);
      expect(out.height, 200);
    });

    test('flattens transparent PNG onto white background when transcoded', () {
      final alphaImg = img.Image(width: 1800, height: 1200, numChannels: 4);
      img.fill(alphaImg, color: img.ColorRgba8(0, 0, 0, 0));
      final pngBytes = Uint8List.fromList(img.encodePng(alphaImg));

      final out = ImageProcessor.processSync(
        bytes: pngBytes,
        format: DetectedImageFormat.png,
      );
      expect(out.format, DetectedImageFormat.jpeg);
      final decoded = img.decodeJpg(out.bytes)!;
      final px = decoded.getPixel(0, 0);
      expect(px.r.toInt(), greaterThan(240));
      expect(px.g.toInt(), greaterThan(240));
      expect(px.b.toInt(), greaterThan(240));
    });
  });
}
