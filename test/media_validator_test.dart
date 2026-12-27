import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yajinshield/services/media_validator.dart';

Uint8List _minimalJpegBytes({bool withEoi = true}) {
  final data = <int>[
    0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01,
    0x01, 0x00, 0x00, 0x01, 0x00, 0x01, 0x00, 0x00,
    // SOF0 16x12
    0xFF, 0xC0, 0x00, 0x0B, 0x08, 0x00, 0x0C, 0x00, 0x10, 0x01, 0x01, 0x11,
    0x00,
    if (withEoi) ...[0xFF, 0xD9],
  ];
  return Uint8List.fromList(data);
}

Uint8List _minimalPngBytes({bool withIend = true}) {
  final data = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // signature
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR
    0x00, 0x00, 0x00, 0x10, // width = 16
    0x00, 0x00, 0x00, 0x0C, // height = 12
    0x08, 0x06, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    if (withIend) ...[
      0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ],
  ];
  return Uint8List.fromList(data);
}

void main() {
  test('reject malformed nested backup records instead of silently dropping them', () {
    for (final raw in [
      '{"rooms":[null]}',
      '{"meters":[42]}',
      '{"meta":{},"keys":[false]}',
      '{"rooms":[{"items":["lost"]}]}',
      '{"rooms":[{"items":[{"photos":[1]}]}]}',
      '{"rooms":[{"id":"a"},{"id":"a"}]}',
      '{"rooms":[{"items":[{"id":"x"},{"id":"x"}]}]}',
    ]) {
      final bytes = Uint8List.fromList(utf8.encode(raw));
      expect(MediaValidator.validateJsonBackupBytes(bytes).isValid, isFalse,
          reason: raw);
    }
  });

  group('MediaValidator magic-byte format detection', () {
    test('detects JPEG and extracts dimensions', () {
      final bytes = _minimalJpegBytes();
      expect(MediaValidator.detectFormat(bytes), DetectedImageFormat.jpeg);
      expect(MediaValidator.isJpegIntact(bytes), isTrue);
      final dims = MediaValidator.extractDimensions(bytes, DetectedImageFormat.jpeg);
      expect(dims?.width, 16);
      expect(dims?.height, 12);
    });

    test('detects PNG and extracts dimensions', () {
      final bytes = _minimalPngBytes();
      expect(MediaValidator.detectFormat(bytes), DetectedImageFormat.png);
      expect(MediaValidator.isPngIntact(bytes), isTrue);
      final dims = MediaValidator.extractDimensions(bytes, DetectedImageFormat.png);
      expect(dims?.width, 16);
      expect(dims?.height, 12);
    });

    test('rejects spoofed text file renamed to .jpg', () {
      final fake = Uint8List.fromList(utf8.encode('not a real image'));
      final res = MediaValidator.validatePhotoBytes(
        bytes: fake,
        currentItemPhotoCount: 0,
        currentTotalPhotoCount: 0,
        currentReportBytes: 0,
        originalFilename: 'fake.jpg',
      );
      expect(res.isValid, isFalse);
      expect(res.format, DetectedImageFormat.unknown);
    });

    test('rejects empty 0-byte file', () {
      final res = MediaValidator.validatePhotoBytes(
        bytes: Uint8List(0),
        currentItemPhotoCount: 0,
        currentTotalPhotoCount: 0,
        currentReportBytes: 0,
      );
      expect(res.isValid, isFalse);
      expect(res.errorMessage, contains('0 字节'));
    });

    test('rejects truncated JPEG without EOI marker', () {
      final truncated = _minimalJpegBytes(withEoi: false);
      final res = MediaValidator.validatePhotoBytes(
        bytes: truncated,
        currentItemPhotoCount: 0,
        currentTotalPhotoCount: 0,
        currentReportBytes: 0,
      );
      expect(res.isValid, isFalse);
      expect(res.errorMessage, contains('截断'));
    });

    test('rejects SVG and HEIC, and routes BMP for JPEG transcoding', () {
      final svg = Uint8List.fromList(utf8.encode('<svg xmlns="http://www.w3.org/2000/svg"></svg>'));
      expect(
        MediaValidator.validatePhotoBytes(
          bytes: svg,
          currentItemPhotoCount: 0,
          currentTotalPhotoCount: 0,
          currentReportBytes: 0,
        ).isValid,
        isFalse,
      );

      final heic = Uint8List.fromList([
        0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70,
        0x68, 0x65, 0x69, 0x63, 0x00, 0x00, 0x00, 0x00,
      ]);
      expect(
        MediaValidator.validatePhotoBytes(
          bytes: heic,
          currentItemPhotoCount: 0,
          currentTotalPhotoCount: 0,
          currentReportBytes: 0,
        ).isValid,
        isFalse,
      );

      final bmp = Uint8List.fromList([0x42, 0x4D, 0x00, 0x00, 0x00, 0x00]);
      final bmpRes = MediaValidator.validatePhotoBytes(
        bytes: bmp,
        currentItemPhotoCount: 0,
        currentTotalPhotoCount: 0,
        currentReportBytes: 0,
      );
      expect(bmpRes.isValid, isTrue);
      expect(bmpRes.hasWarnings, isTrue);
    });

    test('warns on WebP PDF compatibility', () {
      final webp = Uint8List.fromList([
        0x52, 0x49, 0x46, 0x46, 0x20, 0x00, 0x00, 0x00,
        0x57, 0x45, 0x42, 0x50,
      ]);
      final res = MediaValidator.validatePhotoBytes(
        bytes: webp,
        currentItemPhotoCount: 0,
        currentTotalPhotoCount: 0,
        currentReportBytes: 0,
      );
      expect(res.isValid, isTrue);
      expect(res.format, DetectedImageFormat.webp);
      expect(res.hasWarnings, isTrue);
    });

    test('enforces per-item count, total count, and storage quota limits', () {
      final jpg = _minimalJpegBytes();
      expect(
        MediaValidator.validatePhotoBytes(
          bytes: jpg,
          currentItemPhotoCount: MediaValidator.maxPhotosPerItem,
          currentTotalPhotoCount: 6,
          currentReportBytes: 1000,
        ).isValid,
        isFalse,
      );
      expect(
        MediaValidator.validatePhotoBytes(
          bytes: jpg,
          currentItemPhotoCount: 0,
          currentTotalPhotoCount: MediaValidator.maxTotalPhotos,
          currentReportBytes: 1000,
        ).isValid,
        isFalse,
      );
      expect(
        MediaValidator.validatePhotoBytes(
          bytes: jpg,
          currentItemPhotoCount: 0,
          currentTotalPhotoCount: 5,
          currentReportBytes: MediaValidator.storageHardLimitBytes,
        ).isValid,
        isFalse,
      );
    });

    test('safeBase64Decode returns null for malformed input', () {
      expect(MediaValidator.safeBase64Decode('!!!invalid-base64!!!'), isNull);
      expect(MediaValidator.safeBase64Decode(''), isNull);
      expect(MediaValidator.safeBase64Decode(base64Encode([1, 2, 3])), isNotNull);
    });

    test('validates JSON backup structure', () {
      final badJson = Uint8List.fromList(utf8.encode('{broken'));
      expect(MediaValidator.validateJsonBackupBytes(badJson).isValid, isFalse);

      final wrongSchema = Uint8List.fromList(utf8.encode('{"hello":"world"}'));
      expect(MediaValidator.validateJsonBackupBytes(wrongSchema).isValid, isFalse);

      final valid = Uint8List.fromList(utf8.encode('{"meta":{},"meters":[],"rooms":[]}'));
      expect(MediaValidator.validateJsonBackupBytes(valid).isValid, isTrue);
    });
  });
}
