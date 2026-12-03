import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/dashboard/data/mock_dashboard_repository.dart');
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].contains('getUpcomingSessions') || lines[i].contains('UpcomingSession(')) {
      print('${i + 1}: ${lines[i]}');
    }
  }
}
