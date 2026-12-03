import 'dart:io';
import 'dart:convert';
import 'package:archive/archive.dart';

void main() {
  final f = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\academic_forms\PGR11-1 assessor_report.docx.docx');
  final bytes = f.readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes);
  final docXml = archive.findFile('word/document.xml');
  if (docXml != null) {
    final content = utf8.decode(docXml.content as List<int>);
    final plain = content.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ');
    print(plain.substring(0, plain.length > 2500 ? 2500 : plain.length));
  }
}
