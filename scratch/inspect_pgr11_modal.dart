import 'dart:io';

void main() {
  final f = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\widgets\pgr11_1_assessor_report_modal.dart');
  print('Pgr11_1 modal exists: ${f.existsSync()}');
  if (f.existsSync()) {
    print('Lines: ${f.readAsLinesSync().length}');
  }
}
