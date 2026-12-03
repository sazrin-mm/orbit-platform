import 'dart:io';

void main() {
  final cfgFile = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\config\institution_config.dart');
  final lines = cfgFile.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('availableProfiles')) {
      print('institution_config Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 50 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
    }
  }
}
