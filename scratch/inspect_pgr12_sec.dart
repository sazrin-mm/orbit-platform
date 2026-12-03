import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\views\presentation\orbit_presentation_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('16-WORD RULE CHECKER')) {
      print('Line ${i + 1}: ${lines[i]}');
    }
  }
}
