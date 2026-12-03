import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\supervision\models\academic_profile_models.dart');
  final lines = file.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('getProfileByName') || lines[i].contains('class AcademicProfileRepository')) {
      print('Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 40 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
      break;
    }
  }
}
