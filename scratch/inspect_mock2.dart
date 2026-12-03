import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\data\mock_governance_repository.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.contains('09/2026') ||
        line.contains('Tan Wei Ming') ||
        line.contains('Kavitha') ||
        line.contains('PELANTIKAN PENILAI')) {
      print('${i + 1}: ${line.trim()}');
    }
  }
}
