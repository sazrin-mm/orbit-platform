import 'dart:io';
import 'package:archive/archive.dart';
import 'dart:convert';

void inspectDocx(String path) {
  print('=== Inspecting docx: $path ===');
  final bytes = File(path).readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes);
  final docXml = archive.findFile('word/document.xml');
  if (docXml == null) return;
  final content = utf8.decode(docXml.content as List<int>);
  final tRegex = RegExp(r'<w:t[^>]*>(.*?)</w:t>');
  final text = tRegex.allMatches(content).map((m) => m.group(1)!).join('');
  print(text.substring(0, text.length > 1000 ? 1000 : text.length));
}

void main() {
  inspectDocx(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\email and notifications template\TEMPLATE EMAIL_APPOINTMENT AS CHAIRPERSON PROPOSAL DEFENCE _DOCTORATE (1).docx');
  inspectDocx(r'C:\Users\OUM\ORBIT-Development\orbit-platform\local_reference\email and notifications template\TEMPLATE EMAIL_APPOINTMENT AS CHAIRPERSON VIVA VOCE _DOCTORATE.docx');
}
