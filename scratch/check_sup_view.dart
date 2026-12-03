import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/supervision/views/supervisor_monitoring_view.dart');
  final lines = file.readAsLinesSync();
  print('Total lines: ${lines.length}');
  for (var i = 0; i < 60; i++) {
    print('${i + 1}: ${lines[i]}');
  }
}
