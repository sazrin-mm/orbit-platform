import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\models\governance_models.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('programmeShortForm')) {
      print('${i + 1}: ${lines[i].trim()}');
    }
  }
}
