import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

class PickedBytes {
  const PickedBytes(this.bytes, this.name);

  final Uint8List bytes;
  final String name;
}

class PickedText {
  const PickedText(this.text, this.name);

  final String text;
  final String name;
}

class FileService {
  const FileService();

  static const List<String> imageExtensions = [
    'png',
    'jpg',
    'jpeg',
    'bmp',
    'webp',
    'gif',
  ];

  static const List<String> textExtensions = ['txt', 'md', 'text'];

  Future<PickedBytes?> pickImage() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Import image',
      type: FileType.custom,
      allowedExtensions: imageExtensions,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return PickedBytes(bytes, file.name);
  }

  Future<PickedText?> pickTextFile() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Import text',
      type: FileType.custom,
      allowedExtensions: textExtensions,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final text = utf8.decode(bytes, allowMalformed: true)
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
    return PickedText(text, file.name);
  }

  Future<bool> saveBytes({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
  }) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
      dialogTitle: dialogTitle,
    );
    return uri != null;
  }
}
