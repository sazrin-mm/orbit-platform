import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\data\mock_governance_repository.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('Transformational Leadership')) {
      print('${i + 1}: ${lines[i].trim()}');
    }
  }
}
