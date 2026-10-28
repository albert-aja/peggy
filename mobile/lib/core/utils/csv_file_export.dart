import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

class CsvFileExport {
  static String encode(Iterable<List<Object?>> rows) {
    return '\uFEFF${rows.map((row) => row.map((cell) {
      var value = cell?.toString() ?? '';
      if (RegExp(r'^[=+@\-\t\r]').hasMatch(value) && cell is! num) {
        value = "'$value";
      }
      return '"${value.replaceAll('"', '""')}"';
    }).join(',')).join('\r\n')}\r\n';
  }

  static Future<bool> save(String name, String content) async {
    final path = await FilePicker.saveFile(
      dialogTitle: 'Export CSV',
      fileName: name,
      type: FileType.custom,
      allowedExtensions: ['csv'],
      bytes: Uint8List.fromList(utf8.encode(content)),
    );
    return path != null;
  }
}
