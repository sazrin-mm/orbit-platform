import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\dashboard\data\mock_dashboard_repository.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('UpcomingSession(')) {
      print('Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 8 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
    }
  }
}
