import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\candidate\views\candidate_portal_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('MY SUPERVISORY COMMITTEE') || lines[i].contains('supervisory') || lines[i].contains('Zabeda')) {
      print('Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 25 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
      break;
    }
  }
}
