import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\candidate\views\candidate_portal_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('MY SUPERVISORY COMMITTEE')) {
      print('Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 50 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
      break;
    }
  }
}
