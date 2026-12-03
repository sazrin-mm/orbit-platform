import 'dart:io';
import 'package:archive/archive.dart';

void main() {
  readDocx('C:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/academic_forms/PGR11-2  CHAIRPERSON REPORT_PD_[STUDENT NAME]_[CHAIRPERSON NAME].docx', 'pgr11_2');
  readDocx('C:/Users/OUM/ORBIT-Development/orbit-platform/local_reference/academic_forms/PGR09-1_CHAIRPERSON REPORT -VIVA_ (TEMPLATE)docx.docx', 'pgr09_1');
}

void readDocx(String path, String outPrefix) {
  final bytes = File(path).readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes);
  for (final file in archive) {
    if (file.name == 'word/document.xml') {
      final xml = String.fromCharCodes(file.content as List<int>);
      final cleanText = xml.replaceAll(RegExp(r'<w:p[ >]'), '\n').replaceAll(RegExp(r'<[^>]+>'), '');
      File('C:/Users/OUM/ORBIT-Development/orbit-platform/scratch/${outPrefix}_text.txt').writeAsStringSync(cleanText);
      print('Written $outPrefix: ${cleanText.length} chars');
    }
  }
}
