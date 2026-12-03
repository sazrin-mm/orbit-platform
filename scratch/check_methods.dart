import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/supervision/views/supervisor_monitoring_view.dart');
  final lines = file.readAsLinesSync();
  for (var i = 560; i < lines.length; i++) {
    if (lines[i].contains('void _') || lines[i].contains('Notice')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
