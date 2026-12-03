import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/governance/views/widgets/master_paper_table_templates.dart');
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains('sec_pelantikan') || lines[i].contains('CADANGAN PENYELIA')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
