import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/supervision/views/supervisor_monitoring_view.dart');
  final lines = file.readAsLinesSync();
  for (var i = 600; i < lines.length; i++) {
    if (lines[i].contains('_openSendNoticeModal') || lines[i].contains('chat')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
