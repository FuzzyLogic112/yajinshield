import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/inspection.dart';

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

  Future<void> saveReport(InspectionReport report) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(report.toJson()));
  }

  Future<void> clearReport() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
