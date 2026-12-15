import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../core/validators/upload_rules.dart';

/// A file the person chose: where file_picker put it, its size, and its
/// first bytes for UploadRules.
typedef ChosenFile = ({String path, int sizeInBytes, List<int> header});

abstract interface class FilePickService {
  /// Null when the person cancels.
  Future<ChosenFile?> pickDocument();
}

class PluginFilePickService implements FilePickService {
  const PluginFilePickService();

  @override
  Future<ChosenFile?> pickDocument() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
    );
    final file = result.single;
    final path = file.path;
    if (path == null) return null;
    final opened = await File(path).open();
    try {
      final header = await opened.read(UploadRules.headerLength);
      final sizeInBytes = await File(path).length();
      return (path: path, sizeInBytes: sizeInBytes, header: header);
    } finally {
      await opened.close();
    }
  }
}
