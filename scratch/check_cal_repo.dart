import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\schedule_deadlines\views\schedule_deadlines_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('MockDashboardRepository') || lines[i].contains('getOperationalEvents') || lines[i].contains('CalendarEvent')) {
      print('Line ${i+1}: ${lines[i].trim()}');
    }
  }
}
