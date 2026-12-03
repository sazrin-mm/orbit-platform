import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\candidate\views\candidate_portal_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('_isSazrin')) {
      print('Line ${i+1}: ${lines[i].trim()}');
    }
  }
}
