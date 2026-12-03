import 'dart:io';

void main() {
  final regFile = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\canonical\registries\academic_registry.dart');
  final lines = regFile.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].toLowerCase().contains('david') || lines[i].toLowerCase().contains('wong')) {
      print('AcademicRegistry line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 5 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
    }
  }
}
