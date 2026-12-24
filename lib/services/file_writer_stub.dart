import 'dart:typed_data';

/// Web no-op: `FilePicker.saveFile(bytes: ...)` directly triggers browser download.
Future<void> ensureFileWritten(String path, Uint8List bytes) async {}
