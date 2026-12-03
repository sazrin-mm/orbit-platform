import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\widgets\dr_nusrah_academic_commitments_modal.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('SingleChildScrollView') || lines[i].contains('_buildRoleFilterBar')) {
      print('Line ${i + 1}: ${lines[i]}');
      for (int j = i; j < i + 30 && j < lines.length; j++) {
        print('${j + 1}: ${lines[j]}');
      }
      break;
    }
  }
}
