import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\assessor_workspace_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('OUM-TPL-INT-ASSESSOR') || lines[i].contains('APPOINTMENT AS INTERNAL ASSESSOR') || lines[i].contains('_buildAppointmentsTab') || lines[i].contains('buildAppointments')) {
      print('Line ${i + 1}: ${lines[i].trim()}');
    }
  }
}
