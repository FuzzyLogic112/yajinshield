import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../models/inspection.dart';

class MediaService {
  final ImagePicker _picker = ImagePicker();
  final Uuid _uuid = const Uuid();

  /// Picks a compressed photo from camera or gallery and embeds timestamp metadata.
  Future<PhotoAttachment?> pickPhoto({
    required ImageSource source,
    required InspectionMode stage,
    String caption = '',
  }) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 78,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    return PhotoAttachment(
      id: _uuid.v4(),
      base64Data: base64Encode(bytes),
      timestampIso: DateTime.now().toIso8601String(),
      stage: stage,
      caption: caption,
    );
  }

  /// Opens a cross-platform save dialog or download to export JSON backup.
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
    return outputPath ?? fileName;
  }

  /// Lets the user select a JSON backup file and parses it into [InspectionReport].
  Future<InspectionReport?> importJsonBackup() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: '导入押金盾 JSON 备份',
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final bytes = result.files.first.bytes;
    if (bytes == null) return null;

    final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    return InspectionReport.fromJson(decoded);
  }
}
