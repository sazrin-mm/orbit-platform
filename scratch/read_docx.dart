import 'dart:io';
import 'dart:convert';
import 'package:archive/archive.dart';

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\Letter and acceptance template');
  for (final f in dir.listSync()) {
    if (f is File && f.path.endsWith('.docx')) {
      print('=== FILE: ${f.path} ===');
      try {
        final bytes = f.readAsBytesSync();
        final archive = ZipDecoder().decodeBytes(bytes);
        final docXml = archive.findFile('word/document.xml');
        if (docXml != null) {
          final content = utf8.decode(docXml.content as List<int>);
          // strip xml tags
          final plain = content.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ');
          print(plain.substring(0, plain.length > 1500 ? 1500 : plain.length));
        }
      } catch (e) {
        print('Error reading docx: $e');
      }
    }
  }
}
