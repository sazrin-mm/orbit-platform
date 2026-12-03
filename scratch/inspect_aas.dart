import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\canonical\services\assessor_appointment_service.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('Abdul Mutalib') || lines[i].contains('Nusrah') || lines[i].contains('Sazrin') || lines[i].contains('assessorName')) {
      print('Line ${i + 1}: ${lines[i].trim()}');
    }
  }
}
