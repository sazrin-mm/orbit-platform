import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/applications/views/corrections_monitoring_view.dart');
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains('Hafiz') || lines[i].contains('CAND-8839') || lines[i].contains('CAND-8844')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
