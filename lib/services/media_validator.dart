import 'dart:convert';
import 'dart:typed_data';

/// Recognized image formats detected strictly by magic bytes (not file extension).
enum DetectedImageFormat {
  jpeg,
  png,
  webp,
  gif,
  bmp,
  heic,
  tiff,
  svg,
  unknown;

  String get mimeType => switch (this) {
        DetectedImageFormat.jpeg => 'image/jpeg',
        DetectedImageFormat.png => 'image/png',
        DetectedImageFormat.webp => 'image/webp',
        DetectedImageFormat.gif => 'image/gif',
        DetectedImageFormat.bmp => 'image/bmp',
        DetectedImageFormat.heic => 'image/heic',
        DetectedImageFormat.tiff => 'image/tiff',
        DetectedImageFormat.svg => 'image/svg+xml',
        DetectedImageFormat.unknown => 'application/octet-stream',
      };

  String get label => switch (this) {
        DetectedImageFormat.jpeg => 'JPEG',
        DetectedImageFormat.png => 'PNG',
        DetectedImageFormat.webp => 'WebP',
        DetectedImageFormat.gif => 'GIF',
        DetectedImageFormat.bmp => 'BMP',
        DetectedImageFormat.heic => 'HEIC/HEIF',
        DetectedImageFormat.tiff => 'TIFF',
        DetectedImageFormat.svg => 'SVG',
        DetectedImageFormat.unknown => '未知格式',
      };

  /// Whether this format can be directly embedded into PDF without transcoding.
  bool get isPdfSafe =>
      this == DetectedImageFormat.jpeg || this == DetectedImageFormat.png;
}

class PhotoValidationResult {
  const PhotoValidationResult({
    required this.isValid,
    required this.format,
    required this.rawBytes,
    required this.estimatedBase64Bytes,
    this.width,
    this.height,
    this.exifOrientation,
    this.errorMessage,
    this.warnings = const [],
  });

  final bool isValid;
  final DetectedImageFormat format;
  final int rawBytes;
  final int estimatedBase64Bytes;
  final int? width;
  final int? height;
  final int? exifOrientation;
  final String? errorMessage;
  final List<String> warnings;

  bool get hasWarnings => warnings.isNotEmpty;
}

class JsonValidationResult {
  const JsonValidationResult({
    required this.isValid,
    this.data,
    this.errorMessage,
    this.warnings = const [],
  });

  final bool isValid;
  final Map<String, dynamic>? data;
  final String? errorMessage;
  final List<String> warnings;
}

/// Pure-Dart image & JSON validation helper with zero extra pub dependencies.
/// Safe on Android, iOS, Windows, macOS, Linux, and Web (uses Uint8List only, never dart:io).
abstract final class MediaValidator {
  /// Hard single-file upload limit before base64 encoding (15 MB).
  static const int maxSingleFileBytes = 15 * 1024 * 1024;

  /// Target compressed size per photo (350 KB) before showing an optimization tip.
  static const int targetPhotoBytes = 350 * 1024;

  /// Per-item photo count limit.
  static const int maxPhotosPerItem = 6;

  /// Total photo count limit per handover report.
  static const int maxTotalPhotos = 40;

  /// Warning threshold for total serialized report JSON (3.5 MB).
  static const int storageWarningBytes = 3584 * 1024;

  /// Hard safe cap for SharedPreferences / Web localStorage (~5 MB browser quota).
  static const int storageHardLimitBytes = 4608 * 1024;

  /// Maximum allowed JSON backup file size for import (8 MB).
  static const int maxJsonBackupBytes = 8 * 1024 * 1024;

  /// Computes Base64 encoded string length without allocating the encoded string.
  static int estimateBase64Length(int rawLength) =>
      rawLength <= 0 ? 0 : ((rawLength + 2) ~/ 3) * 4;

  /// Safely decodes Base64 data, returning null on malformed input instead of throwing.
  static Uint8List? safeBase64Decode(String? data) {
    if (data == null || data.isEmpty) return null;
    try {
      final normalized = data.contains(',') ? data.split(',').last : data;
      final bytes = base64Decode(normalized.trim());
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  /// Detects file format purely from binary magic-byte signatures.
  static DetectedImageFormat detectFormat(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return DetectedImageFormat.jpeg;
    }

    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return DetectedImageFormat.png;
    }

    if (bytes.length >= 12 &&
        bytes[0] == 0x52 && // R
        bytes[1] == 0x49 && // I
        bytes[2] == 0x46 && // F
        bytes[3] == 0x46 && // F
        bytes[8] == 0x57 && // W
        bytes[9] == 0x45 && // E
        bytes[10] == 0x42 && // B
        bytes[11] == 0x50) {
      return DetectedImageFormat.webp;
    }

    if (bytes.length >= 6 &&
        bytes[0] == 0x47 && // G
        bytes[1] == 0x49 && // I
        bytes[2] == 0x46 && // F
        bytes[3] == 0x38 && // 8
        (bytes[4] == 0x37 || bytes[4] == 0x39) && // 7 or 9
        bytes[5] == 0x61) {
      return DetectedImageFormat.gif;
    }

    if (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return DetectedImageFormat.bmp;
    }

    if (bytes.length >= 12 &&
        bytes[4] == 0x66 && // f
        bytes[5] == 0x74 && // t
        bytes[6] == 0x79 && // y
        bytes[7] == 0x70) {
      final brand = String.fromCharCodes(bytes.sublist(8, 12)).toLowerCase();
      if (brand == 'heic' ||
          brand == 'heix' ||
          brand == 'hevc' ||
          brand == 'hevx' ||
          brand == 'heim' ||
          brand == 'heis' ||
          brand == 'mif1' ||
          brand == 'msf1') {
        return DetectedImageFormat.heic;
      }
    }

    if (bytes.length >= 4 &&
        ((bytes[0] == 0x49 &&
                bytes[1] == 0x49 &&
                bytes[2] == 0x2A &&
                bytes[3] == 0x00) ||
            (bytes[0] == 0x4D &&
                bytes[1] == 0x4D &&
                bytes[2] == 0x00 &&
                bytes[3] == 0x2A))) {
      return DetectedImageFormat.tiff;
    }

    // Check text-based SVG header in first 256 bytes.
    final headLen = bytes.length < 256 ? bytes.length : 256;
    final headText =
        utf8.decode(bytes.sublist(0, headLen), allowMalformed: true).trimLeft().toLowerCase();
    if (headText.startsWith('<svg') ||
        (headText.startsWith('<?xml') && headText.contains('<svg'))) {
      return DetectedImageFormat.svg;
    }

    return DetectedImageFormat.unknown;
  }

  /// Checks whether JPEG bytes contain a valid EOI marker (0xFF 0xD9) near the end.
  static bool isJpegIntact(Uint8List bytes) {
    if (bytes.length < 4) return false;
    if (bytes[0] != 0xFF || bytes[1] != 0xD8 || bytes[2] != 0xFF) return false;
    final searchStart = bytes.length > 64 ? bytes.length - 64 : 2;
    for (int i = bytes.length - 2; i >= searchStart; i--) {
      if (bytes[i] == 0xFF && bytes[i + 1] == 0xD9) {
        return true;
      }
    }
    return false;
  }

  /// Checks whether PNG bytes end with an IEND chunk signature.
  static bool isPngIntact(Uint8List bytes) {
    if (bytes.length < 20) return false;
    final searchStart = bytes.length > 64 ? bytes.length - 64 : 8;
    for (int i = bytes.length - 8; i >= searchStart; i--) {
      if (bytes[i] == 0x49 && // I
          bytes[i + 1] == 0x45 && // E
          bytes[i + 2] == 0x4E && // N
          bytes[i + 3] == 0x44) {
        return true;
      }
    }
    return false;
  }

  /// Extracts pixel dimensions (width, height) from PNG IHDR or JPEG SOF0/SOF2.
  static ({int width, int height})? extractDimensions(
    Uint8List bytes,
    DetectedImageFormat format,
  ) {
    try {
      if (format == DetectedImageFormat.png && bytes.length >= 24) {
        final bd = ByteData.sublistView(bytes);
        final w = bd.getUint32(16, Endian.big);
        final h = bd.getUint32(20, Endian.big);
        if (w > 0 && h > 0) return (width: w, height: h);
      } else if (format == DetectedImageFormat.jpeg) {
        int i = 2;
        while (i + 9 < bytes.length) {
          if (bytes[i] != 0xFF) {
            i++;
            continue;
          }
          final marker = bytes[i + 1];
          // Skip padding 0xFF bytes
          if (marker == 0xFF) {
            i++;
            continue;
          }
          // Standalone markers
          if (marker == 0xD8 || marker == 0xD9 || marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) {
            i += 2;
            continue;
          }
          if (i + 3 >= bytes.length) break;
          final segLen = (bytes[i + 2] << 8) | bytes[i + 3];
          if (segLen < 2) break;
          // SOF0 / SOF1 / SOF2 markers contain image dimensions
          if ((marker == 0xC0 || marker == 0xC1 || marker == 0xC2) && i + 8 < bytes.length) {
            final h = (bytes[i + 5] << 8) | bytes[i + 6];
            final w = (bytes[i + 7] << 8) | bytes[i + 8];
            if (w > 0 && h > 0) return (width: w, height: h);
          }
          i += 2 + segLen;
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Extracts EXIF Orientation tag (0x0112) from JPEG APP1 segment if present.
  static int? extractJpegExifOrientation(Uint8List bytes) {
    try {
      int i = 2;
      while (i + 4 < bytes.length) {
        if (bytes[i] != 0xFF) break;
        final marker = bytes[i + 1];
        if (marker == 0xDA || marker == 0xD9) break; // SOS or EOI
        final segLen = (bytes[i + 2] << 8) | bytes[i + 3];
        if (segLen < 2 || i + 2 + segLen > bytes.length) break;

        if (marker == 0xE1 && segLen > 14) {
          final start = i + 4;
          // "Exif\0\0"
          if (bytes[start] == 0x45 &&
              bytes[start + 1] == 0x78 &&
              bytes[start + 2] == 0x69 &&
              bytes[start + 3] == 0x66 &&
              bytes[start + 4] == 0x00 &&
              bytes[start + 5] == 0x00) {
            final tiff = start + 6;
            if (tiff + 8 > bytes.length) return null;
            final littleEndian = bytes[tiff] == 0x49 && bytes[tiff + 1] == 0x49;
            final bigEndian = bytes[tiff] == 0x4D && bytes[tiff + 1] == 0x4D;
            if (!littleEndian && !bigEndian) return null;

            final endian = littleEndian ? Endian.little : Endian.big;
            final bd = ByteData.sublistView(bytes);
            final ifdOffset = bd.getUint32(tiff + 4, endian);
            final ifdStart = tiff + ifdOffset;
            if (ifdStart + 2 > bytes.length) return null;
            final entryCount = bd.getUint16(ifdStart, endian);
            for (int e = 0; e < entryCount; e++) {
              final entry = ifdStart + 2 + e * 12;
              if (entry + 12 > bytes.length) break;
              final tag = bd.getUint16(entry, endian);
              if (tag == 0x0112) {
                return bd.getUint16(entry + 8, endian);
              }
            }
          }
        }
        i += 2 + segLen;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Validates an uploaded photo against format allowlist, integrity, file size,
  /// per-item/total photo counts, and local storage quota.
  static PhotoValidationResult validatePhotoBytes({
    required Uint8List bytes,
    required int currentItemPhotoCount,
    required int currentTotalPhotoCount,
    required int currentReportBytes,
    String? originalFilename,
    bool checkQuota = true,
  }) {
    final rawLen = bytes.length;
    final b64Len = estimateBase64Length(rawLen);

    if (rawLen == 0) {
      return const PhotoValidationResult(
        isValid: false,
        format: DetectedImageFormat.unknown,
        rawBytes: 0,
        estimatedBase64Bytes: 0,
        errorMessage: '所选文件为空（0 字节），请重新选择有效照片。',
      );
    }

    if (rawLen > maxSingleFileBytes) {
      final mb = (rawLen / (1024 * 1024)).toStringAsFixed(1);
      return PhotoValidationResult(
        isValid: false,
        format: detectFormat(bytes),
        rawBytes: rawLen,
        estimatedBase64Bytes: b64Len,
        errorMessage: '单张图片过大（$mb MB），超出 15 MB 上限。请先压缩或截屏后再上传。',
      );
    }

    if (currentItemPhotoCount >= maxPhotosPerItem) {
      return PhotoValidationResult(
        isValid: false,
        format: detectFormat(bytes),
        rawBytes: rawLen,
        estimatedBase64Bytes: b64Len,
        errorMessage: '单项最多添加 $maxPhotosPerItem 张凭证照片，请先移除不需要的照片。',
      );
    }

    if (currentTotalPhotoCount >= maxTotalPhotos) {
      return PhotoValidationResult(
        isValid: false,
        format: detectFormat(bytes),
        rawBytes: rawLen,
        estimatedBase64Bytes: b64Len,
        errorMessage: '整份报告最多保存 $maxTotalPhotos 张照片，建议先导出 PDF/JSON 备份。',
      );
    }

    final format = detectFormat(bytes);
    final warnings = <String>[];

    // Strict allowlist rejection with helpful Chinese guidance
    switch (format) {
      case DetectedImageFormat.unknown:
        return PhotoValidationResult(
          isValid: false,
          format: format,
          rawBytes: rawLen,
          estimatedBase64Bytes: b64Len,
          errorMessage: '不支持或已损坏的文件内容（即使后缀为图片）。请上传标准 JPEG 或 PNG 照片。',
        );
      case DetectedImageFormat.svg:
        return PhotoValidationResult(
          isValid: false,
          format: format,
          rawBytes: rawLen,
          estimatedBase64Bytes: b64Len,
          errorMessage: '不支持 SVG 矢量图上传（存在安全及 PDF 兼容风险），请转换为 PNG 或 JPEG。',
        );
      case DetectedImageFormat.heic:
        return PhotoValidationResult(
          isValid: false,
          format: format,
          rawBytes: rawLen,
          estimatedBase64Bytes: b64Len,
          errorMessage: '暂不支持直接解析 HEIC/HEIF 照片，请在手机相册或导出设置中选择“兼容性最佳（JPEG）”后重试。',
        );
      case DetectedImageFormat.tiff:
        warnings.add('TIFF 格式将自动转码压缩为标准 JPEG 以兼容 PDF 与本地存储。');
      case DetectedImageFormat.bmp:
        warnings.add('BMP 未压缩格式将自动转码压缩为标准 JPEG。');
      case DetectedImageFormat.webp:
        warnings.add('WebP 格式将自动转码为标准 JPEG 以确保离线 PDF 正常嵌入。');
      case DetectedImageFormat.gif:
        warnings.add('GIF 动图将提取首帧并自动转码为标准 JPEG。');
      case DetectedImageFormat.jpeg:
        if (!isJpegIntact(bytes)) {
          return PhotoValidationResult(
            isValid: false,
            format: format,
            rawBytes: rawLen,
            estimatedBase64Bytes: b64Len,
            errorMessage: 'JPEG 文件数据不完整或已截断（缺少结束标记），请重新拍摄或选择照片。',
          );
        }
      case DetectedImageFormat.png:
        if (!isPngIntact(bytes)) {
          return PhotoValidationResult(
            isValid: false,
            format: format,
            rawBytes: rawLen,
            estimatedBase64Bytes: b64Len,
            errorMessage: 'PNG 文件数据不完整或已损坏，请重新选择图片。',
          );
        }
    }

    // Check total storage quota (Web localStorage ~5 MB safety!)
    if (checkQuota && currentReportBytes + b64Len > storageHardLimitBytes) {
      final usedMb = (currentReportBytes / (1024 * 1024)).toStringAsFixed(2);
      final addMb = (b64Len / (1024 * 1024)).toStringAsFixed(2);
      return PhotoValidationResult(
        isValid: false,
        format: format,
        rawBytes: rawLen,
        estimatedBase64Bytes: b64Len,
        errorMessage:
            '本地存储空间即将达到上限（当前已用 $usedMb MB，本张编码后需 $addMb MB，上限 4.50 MB）。请先导出备份或删除旧照片/压缩图片。',
      );
    }

    if (rawLen > targetPhotoBytes) {
      final kb = (rawLen / 1024).round();
      warnings.add('当前照片体积为 ${kb} KB（高于建议值 350 KB），若后续需存大量照片建议压缩后上传。');
    }

    if (checkQuota && currentReportBytes + b64Len > storageWarningBytes) {
      final nextMb =
          ((currentReportBytes + b64Len) / (1024 * 1024)).toStringAsFixed(2);
      warnings.add('报告本地存储已达 $nextMb MB，接近浏览器 5 MB 安全线，建议及时导出 PDF/JSON 备份。');
    }

    final dims = extractDimensions(bytes, format);
    final exifOri = format == DetectedImageFormat.jpeg
        ? extractJpegExifOrientation(bytes)
        : null;
    if (exifOri != null && exifOri != 1) {
      warnings.add('检测到照片含 EXIF 旋转标记（Orientation=$exifOri），PDF 中可能出现方向偏移。');
    }

    // Note when filename extension disagrees with actual binary header
    if (originalFilename != null && originalFilename.contains('.')) {
      final ext = originalFilename.split('.').last.toLowerCase();
      final mismatch = (ext == 'jpg' || ext == 'jpeg') && format != DetectedImageFormat.jpeg ||
          ext == 'png' && format != DetectedImageFormat.png;
      if (mismatch) {
        warnings.add('文件后缀为 .$ext，但实际内容为 ${format.label} 格式，已按真实格式处理。');
      }
    }

    return PhotoValidationResult(
      isValid: true,
      format: format,
      rawBytes: rawLen,
      estimatedBase64Bytes: b64Len,
      width: dims?.width,
      height: dims?.height,
      exifOrientation: exifOri,
      warnings: warnings,
    );
  }

  /// Validates JSON backup bytes before parsing into [InspectionReport].
  static JsonValidationResult validateJsonBackupBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      return const JsonValidationResult(
        isValid: false,
        errorMessage: '备份文件为空（0 字节）。',
      );
    }
    if (bytes.length > maxJsonBackupBytes) {
      final mb = (bytes.length / (1024 * 1024)).toStringAsFixed(1);
      return JsonValidationResult(
        isValid: false,
        errorMessage: 'JSON 备份文件过大（$mb MB），超出 8 MB 安全导入上限。',
      );
    }

    final String text;
    try {
      text = utf8.decode(bytes);
    } catch (_) {
      return const JsonValidationResult(
        isValid: false,
        errorMessage: '文件编码非 UTF-8，无法解析为押金盾 JSON 备份。',
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      return const JsonValidationResult(
        isValid: false,
        errorMessage: 'JSON 格式错误，文件可能已损坏或不是有效备份。',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return const JsonValidationResult(
        isValid: false,
        errorMessage: 'JSON 顶层结构必须为对象（{ ... }）。',
      );
    }

    final warnings = <String>[];
    final hasKnownKeys = decoded.containsKey('rooms') ||
        decoded.containsKey('meters') ||
        decoded.containsKey('meta');
    if (!hasKnownKeys) {
      return const JsonValidationResult(
        isValid: false,
        errorMessage: '未检测到押金盾报告字段（meta / meters / rooms），请确认所选备份文件正确。',
      );
    }

    // The model filters out non-object entries. Reject these before an
    // import can replace an existing report with a partial copy.
    bool validRecords(Map<String, dynamic> parent, List<String> path) {
      final field = path.first;
      if (!parent.containsKey(field)) return true;
      final entries = parent[field];
      if (entries is! List) return false;
      final ids = <String>{};
      for (final entry in entries) {
        if (entry is! Map<String, dynamic>) return false;
        final id = entry['id'];
        if (id != null &&
            (id is! String || id.trim().isEmpty || !ids.add(id))) {
          return false;
        }
        if (path.length > 1 && !validRecords(entry, path.sublist(1))) {
          return false;
        }
      }
      return true;
    }

    if ((decoded.containsKey('meta') && decoded['meta'] is! Map) ||
        !validRecords(decoded, const ['rooms', 'items', 'photos']) ||
        !validRecords(decoded, const ['meters']) ||
        !validRecords(decoded, const ['keys'])) {
      return const JsonValidationResult(
        isValid: false,
        errorMessage: '备份记录结构异常或存在重复编号，已取消导入，请核对原始备份。',
      );
    }

    if (bytes.length > storageHardLimitBytes) {
      warnings.add('导入文件体积较大，本地浏览器存储可能无法完整持久化。');
    }

    return JsonValidationResult(
      isValid: true,
      data: decoded,
      warnings: warnings,
    );
  }
}
