import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\views\assessor_workspace_view.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('Widget _buildRubricTab') || lines[i].contains('Widget _buildAssessorReportsTab')) {
      print('Line ${i + 1}: ${lines[i].trim()}');
      for (int j = i; j < i + 25 && j < lines.length; j++) {
        print('${j + 1}: ${lines[j]}');
      }
    }
  }
}
