import 'dart:io';
import 'dart:convert';
import 'package:archive/archive.dart';

void main() {
  final f = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\Letter and acceptance template\LETTER MERGE_Appoinment Letter-Examiner_EXTERNAL_NEW TEMPLATE - Copy.docx');
  final bytes = f.readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes);
  final docXml = archive.findFile('word/document.xml');
  if (docXml != null) {
    final content = utf8.decode(docXml.content as List<int>);
    final plain = content.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ');
    print(plain);
  }
}
