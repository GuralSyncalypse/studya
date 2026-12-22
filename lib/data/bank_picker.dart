import 'dart:convert';

import 'package:file_picker/file_picker.dart';

Future<String?> pickBankSource() async {
  final result = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['json'],
  );
  if (result == null) {
    return null;
  }
  final bytes = await result.readAsBytes();
  return utf8.decode(bytes);
}
