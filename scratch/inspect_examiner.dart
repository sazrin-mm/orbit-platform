import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\examiner_workspace_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('Sazrin') ||
        lines[i].contains('DBA') ||
        lines[i].contains('Honorarium') ||
        lines[i].contains('RM 700') ||
        lines[i].contains('RM 300') ||
        lines[i].contains('OUM-DBA') ||
        lines[i].contains('Notifications') ||
        lines[i].contains('My Profile')) {
      print('Line ${i + 1}: ${lines[i].trim()}');
    }
  }
}
