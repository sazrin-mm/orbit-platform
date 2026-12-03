import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\assessor_workspace_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('Abdul Mutalib') ||
        lines[i].contains('OUM-TPL-INT-ASSESSOR') ||
        lines[i].contains('Honorarium Entitlement') ||
        lines[i].contains('RM 300.00') ||
        lines[i].contains('Appointments & Letters') ||
        lines[i].contains('PGR12-1 Assessor Report') ||
        lines[i].contains('Assessor Report (PGR12-1)')) {
      print('Line ${i + 1}: ${lines[i].trim()}');
    }
  }
}
