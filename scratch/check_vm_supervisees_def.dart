import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\applications\view_models\applications_view_model.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('List<SuperviseeModel> getDynamicSupervisees')) {
      print('Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 60 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
      break;
    }
  }
}
