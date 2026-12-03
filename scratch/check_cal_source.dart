import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\schedule_deadlines\views\schedule_deadlines_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('getUpcomingEvents') || lines[i].contains('eventsMap') || lines[i].contains('sessions') || lines[i].contains('_allEvents')) {
      print('Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 5 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
      break;
    }
  }
}
