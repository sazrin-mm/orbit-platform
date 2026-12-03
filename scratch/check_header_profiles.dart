import 'dart:io';

void main() {
  final headerFile = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\shared\shell\orbit_header.dart');
  final lines = headerFile.readAsLinesSync();
  for (int i = 0; i < lines.length; i++) {
    if (lines[i].contains('activeProfile') || lines[i].contains('switchProfile') || lines[i].contains('setProfile') || lines[i].contains('availableProfiles')) {
      print('orbit_header Line ${i+1}: ${lines[i].trim()}');
      for (int j = 1; j <= 5 && i + j < lines.length; j++) {
        print('   +${j}: ${lines[i+j].trim()}');
      }
    }
  }
}
