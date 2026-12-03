import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\assessor_workspace_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 2650; i < 2880 && i < lines.length; i++) {
    print('${i + 1}: ${lines[i]}');
  }
}
