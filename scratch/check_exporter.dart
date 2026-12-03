import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/shared/services/master_paper_exporter.dart');
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains('download') || lines[i].contains('Pdf') || lines[i].contains('compile')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
