import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\canonical\services\assessor_appointment_service.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('sazrinProposalSections')) {
      print('Line ${i + 1}: ${lines[i].trim()}');
      for (int j = i; j < i + 40 && j < lines.length; j++) {
        print('${j + 1}: ${lines[j]}');
      }
      break;
    }
  }
}
