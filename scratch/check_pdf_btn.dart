import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/governance/views/widgets/papers_and_agenda_view.dart');
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains('Download PDF') || lines[i].contains('exportPdf')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
