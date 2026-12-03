import 'dart:io';
import 'dart:convert';
import 'package:archive/archive.dart';

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\Letter and acceptance template');
  for (final f in dir.listSync()) {
    if (f is File && f.path.endsWith('.docx')) {
      print('==============================================');
      print('FILE: ${f.path}');
      print('==============================================');
      try {
        final bytes = f.readAsBytesSync();
        final archive = ZipDecoder().decodeBytes(bytes);
        final docXml = archive.findFile('word/document.xml');
        if (docXml != null) {
          final content = utf8.decode(docXml.content as List<int>);
          final plain = content.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ');
          print(plain);
        }
      } catch (e) {
        print('Error reading docx: $e');
      }
    }
  }
}
