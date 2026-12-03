import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\applications\views\proposal_defence_operations_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('Faridah') || lines[i].contains('Tan Sri') || lines[i].contains('Chong Kar Wai')) {
      print('Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 5 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
    }
  }
}
