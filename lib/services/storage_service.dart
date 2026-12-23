import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/inspection.dart';
import 'media_validator.dart';

class StorageSaveResult {
  const StorageSaveResult({
    required this.success,
    required this.serializedBytes,
    this.errorMessage,
    this.warningMessage,
  });

  final bool success;
  final int serializedBytes;
  final String? errorMessage;
  final String? warningMessage;
}

class StorageService {
  static const String _storageKey = 'yajinshield_report_v1';

  Future<InspectionReport?> loadReport() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return InspectionReport.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<StorageSaveResult> saveReport(InspectionReport report) async {
    try {
      final encoded = jsonEncode(report.toJson());
      final byteLen = utf8.encode(encoded).length;

      if (byteLen > MediaValidator.storageHardLimitBytes) {
        final mb = (byteLen / (1024 * 1024)).toStringAsFixed(2);
        return StorageSaveResult(
          success: false,
          serializedBytes: byteLen,
          errorMessage:
              '本地存储空间已超出浏览器 5 MB 安全上限（当前 $mb MB），本次更改可能无法持久化，请删除部分照片或导出 JSON 备份。',
        );
      }

      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setString(_storageKey, encoded);
      if (!ok) {
        return StorageSaveResult(
          success: false,
          serializedBytes: byteLen,
          errorMessage: '写入本地存储失败，请检查设备剩余空间或导出 JSON 备份。',
        );
      }

      String? warning;
      if (byteLen > MediaValidator.storageWarningBytes) {
        final mb = (byteLen / (1024 * 1024)).toStringAsFixed(2);
        warning = '报告已占 $mb MB，接近浏览器 5 MB 上限，建议及时导出 PDF/JSON 备份。';
      }

      return StorageSaveResult(
        success: true,
        serializedBytes: byteLen,
        warningMessage: warning,
      );
    } catch (e) {
      return StorageSaveResult(
        success: false,
        serializedBytes: 0,
        errorMessage: '本地存储写入异常（可能已达浏览器配额上限）：$e',
      );
    }
  }

  Future<void> clearReport() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
