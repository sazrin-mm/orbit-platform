import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\assessor_workspace_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('Abdul Mutalib') || lines[i].contains('Mutalib')) {
      print('Line ${i + 1}: ${lines[i].trim()}');
    }
  }
}
