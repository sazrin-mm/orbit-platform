import 'dart:io';

void main() {
  final f1 = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\assessor_workspace_view.dart');
  final f2 = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\examiner_workspace_view.dart');
  print('Assessor lines: ${f1.readAsLinesSync().length}');
  print('Examiner lines: ${f2.readAsLinesSync().length}');
}
