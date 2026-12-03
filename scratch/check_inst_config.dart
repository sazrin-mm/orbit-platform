import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\config\institution_config.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].toLowerCase().contains('david') || lines[i].toLowerCase().contains('wong')) {
      print('Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 12 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
    }
  }
}
