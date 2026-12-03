import 'dart:io';
import 'package:archive/archive.dart';
import 'dart:convert';

void readDoc(String path) {
  print('=== Document: $path ===');
  final bytes = File(path).readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes);
  final docXml = archive.findFile('word/document.xml');
  if (docXml == null) return;
  final content = utf8.decode(docXml.content as List<int>);
  final tRegex = RegExp(r'<w:t[^>]*>(.*?)</w:t>');
  final text = tRegex.allMatches(content).map((m) => m.group(1)!).join(' ');
  print(text.substring(0, text.length > 800 ? 800 : text.length));
}

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\academic_forms');
  for (final f in dir.listSync()) {
    if (f is File && f.path.contains('CHAIRPERSON')) {
      readDoc(f.path);
    }
  }
}
