import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../models/inspection.dart';
import 'file_writer.dart';
import 'image_processor.dart';
import 'media_validator.dart';

class MediaPickOutcome {
  const MediaPickOutcome({
    this.photo,
    this.errorMessage,
    this.warnings = const [],
    this.cancelled = false,
  });

  final PhotoAttachment? photo;
  final String? errorMessage;
  final List<String> warnings;
  final bool cancelled;

  bool get isSuccess => photo != null;
}

class JsonImportOutcome {
  const JsonImportOutcome({
    this.report,
    this.errorMessage,
    this.warnings = const [],
    this.cancelled = false,
  });

  final InspectionReport? report;
  final String? errorMessage;
  final List<String> warnings;
  final bool cancelled;
}

class MediaService {
  final ImagePicker _picker = ImagePicker();
  final Uuid _uuid = const Uuid();

  /// Picks a photo from camera or gallery, validates magic bytes & integrity,
  /// runs pure-Dart cross-platform processing (EXIF bake, metadata strip,
  /// WebP/GIF/BMP/TIFF -> JPEG transcode, adaptive compression <= 1600px / ~350KB),
  /// and enforces local storage quota against the *compressed* Base64 footprint.
  Future<MediaPickOutcome> pickPhotoValidated({
    required ImageSource source,
    required InspectionMode stage,
    required int currentItemPhotoCount,
    required int currentTotalPhotoCount,
    required int currentReportBytes,
    String caption = '',
  }) async {
    // Do NOT pass maxWidth/maxHeight/imageQuality to ImagePicker:
    // on Web that causes browser canvas pre-transcoding, which bypasses
    // MediaValidator (SVG/truncated-file checks) and turns transparent PNGs
    // with .jpg extensions into black-background JPEGs.
    // All scaling, EXIF baking, white-matte flattening, and compression are
    // performed deterministically by ImageProcessor below.
    final file = await _picker.pickImage(source: source);
    if (file == null) {
      return const MediaPickOutcome(cancelled: true);
    }

    // Check raw file length before allocating large buffers when supported.
    final rawLength = await file.length();
    if (rawLength > MediaValidator.maxSingleFileBytes) {
      final mb = (rawLength / (1024 * 1024)).toStringAsFixed(1);
      return MediaPickOutcome(
        errorMessage: '单张图片过大（$mb MB），超出 15 MB 上限。请先压缩或截屏后再上传。',
      );
    }

    final Uint8List rawBytes = await file.readAsBytes();
    final validation = MediaValidator.validatePhotoBytes(
      bytes: rawBytes,
      currentItemPhotoCount: currentItemPhotoCount,
      currentTotalPhotoCount: currentTotalPhotoCount,
      currentReportBytes: currentReportBytes,
      originalFilename: file.name,
      checkQuota: false, // check quota *after* adaptive compression!
    );

    if (!validation.isValid) {
      return MediaPickOutcome(
        errorMessage: validation.errorMessage ?? '图片校验未通过，请重新选择。',
      );
    }

    // Cross-platform pure-Dart processing (isolate on native, safe on Web).
    final ProcessedImageResult processed;
    try {
      processed = await ImageProcessor.process(
        bytes: rawBytes,
        format: validation.format,
      );
    } catch (e) {
      return MediaPickOutcome(
        errorMessage: '图片处理/转码失败，请换一张 JPEG 或 PNG 重试：$e',
      );
    }

    final compressedB64Len =
        MediaValidator.estimateBase64Length(processed.compressedBytes);
    if (currentReportBytes + compressedB64Len >
        MediaValidator.storageHardLimitBytes) {
      final usedMb = (currentReportBytes / (1024 * 1024)).toStringAsFixed(2);
      final addMb = (compressedB64Len / (1024 * 1024)).toStringAsFixed(2);
      return MediaPickOutcome(
        errorMessage:
            '本地存储空间即将达到上限（当前已用 $usedMb MB，压缩后仍需 $addMb MB，上限 4.50 MB）。请先导出备份或删除旧照片。',
      );
    }

    final notices = <String>[
      ...validation.warnings.where((w) => w.contains('文件后缀为')),
      ...processed.notes,
    ];
    if (currentReportBytes + compressedB64Len >
        MediaValidator.storageWarningBytes) {
      final nextMb =
          ((currentReportBytes + compressedB64Len) / (1024 * 1024))
              .toStringAsFixed(2);
      notices.add('报告本地存储已达 $nextMb MB，接近浏览器 5 MB 安全线，建议及时导出 PDF/JSON 备份。');
    }

    final attachment = PhotoAttachment(
      id: _uuid.v4(),
      base64Data: base64Encode(processed.bytes),
      timestampIso: DateTime.now().toIso8601String(),
      stage: stage,
      caption: caption,
      mimeType: processed.mimeType,
      byteSize: processed.compressedBytes,
      width: processed.width,
      height: processed.height,
    );

    return MediaPickOutcome(
      photo: attachment,
      warnings: notices,
    );
  }

  /// Backward-compatible wrapper returning only the validated & compressed [PhotoAttachment].
  Future<PhotoAttachment?> pickPhoto({
    required ImageSource source,
    required InspectionMode stage,
    String caption = '',
  }) async {
    final outcome = await pickPhotoValidated(
      source: source,
      stage: stage,
      currentItemPhotoCount: 0,
      currentTotalPhotoCount: 0,
      currentReportBytes: 0,
      caption: caption,
    );
    if (!outcome.isSuccess) {
      if (outcome.cancelled) return null;
      throw FormatException(outcome.errorMessage ?? '图片校验失败');
    }
    return outcome.photo;
  }

  /// Opens a cross-platform save dialog or browser download to export JSON backup.
  /// Returns null when the user cancels the save dialog on native/desktop platforms.
  Future<String?> exportJsonBackup(InspectionReport report) async {
    final content = report.toPrettyJson();
    final bytes = Uint8List.fromList(utf8.encode(content));
    final dateTag = DateTime.now().toIso8601String().split('T').first;
    final fileName = 'yajinshield-backup-$dateTag.json';

    final outputPath = await FilePicker.platform.saveFile(
      dialogTitle: '导出押金盾 JSON 备份',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: bytes,
    );
    if (kIsWeb) {
      // On Web, FilePicker.saveFile triggers a direct browser download and returns null.
      return fileName;
    }
    if (outputPath == null || outputPath.trim().isEmpty) {
      return null;
    }
    await ensureFileWritten(outputPath, bytes);
    return outputPath;
  }

  /// Lets the user select a JSON backup file and validates structure, size,
  /// and UTF-8 encoding before parsing into [InspectionReport].
  Future<JsonImportOutcome> importJsonBackupValidated() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: '导入押金盾 JSON 备份',
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      return const JsonImportOutcome(cancelled: true);
    }

    final bytes = result.files.first.bytes;
    if (bytes == null) {
      return const JsonImportOutcome(
        errorMessage: '无法读取文件内容（bytes 为空），请重试或更换文件。',
      );
    }

    final validation = MediaValidator.validateJsonBackupBytes(bytes);
    if (!validation.isValid || validation.data == null) {
      return JsonImportOutcome(
        errorMessage: validation.errorMessage ?? '备份文件格式无效。',
      );
    }

    try {
      final report = InspectionReport.fromJson(validation.data!);
      return JsonImportOutcome(
        report: report,
        warnings: validation.warnings,
      );
    } catch (e) {
      return JsonImportOutcome(
        errorMessage: '解析备份数据失败：$e',
      );
    }
  }

  /// Backward-compatible wrapper.
  Future<InspectionReport?> importJsonBackup() async {
    final outcome = await importJsonBackupValidated();
    if (outcome.cancelled) return null;
    if (outcome.report == null) {
      throw FormatException(outcome.errorMessage ?? '导入失败');
    }
    return outcome.report;
  }
}
