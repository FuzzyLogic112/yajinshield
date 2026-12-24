import 'dart:io';
import 'dart:typed_data';

/// Ensures exported backup bytes are actually written on desktop platforms
/// where `FilePicker.saveFile` may only return a chosen path without writing.
Future<void> ensureFileWritten(String path, Uint8List bytes) async {
  final file = File(path);
  if (!await file.exists() || await file.length() != bytes.length) {
    await file.writeAsBytes(bytes, flush: true);
  }
}
