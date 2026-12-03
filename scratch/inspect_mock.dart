import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\data\mock_governance_repository.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.contains('Ahmad Razak') ||
        line.contains('CGS-2023-8819') ||
        line.contains('Zabidi') ||
        line.contains('Zulkifli Rahman') ||
        line.contains('Faridah')) {
      print('${i + 1}: ${line.trim()}');
    }
  }
}
