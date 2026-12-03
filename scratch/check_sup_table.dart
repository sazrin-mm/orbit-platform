import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/supervision/views/supervisor_monitoring_view.dart');
  final lines = file.readAsLinesSync();
  for (var i = 200; i < 400 && i < lines.length; i++) {
    if (lines[i].contains('Current Stage') || lines[i].contains('Send Notice') || lines[i].contains('DataTable') || lines[i].contains('DataColumn')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
