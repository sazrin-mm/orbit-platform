import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/shared/services/master_paper_pdf_builder.dart');
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains('Pelantikan Penyelia') || lines[i].contains('sec_pelantikan') || lines[i].contains('supervisors')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
