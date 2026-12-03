import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\canonical\services\proposal_payload_repository.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('MAXIMIZING JOB PERFORMANCE') || lines[i].contains('Sazrin_DBA_Proposal') || lines[i].contains('pages')) {
      if (lines[i].contains('MAXIMIZING JOB PERFORMANCE') || lines[i].contains('Sazrin')) {
        print('Line ${i + 1}: ${lines[i].trim()}');
      }
    }
  }
}
