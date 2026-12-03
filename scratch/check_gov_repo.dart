import 'dart:io';

void main() {
  final govFile = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\governance\data\mock_governance_repository.dart');
  final lines = govFile.readAsLinesSync();
  final searchNames = [
    'Mohd Faiz', 'Nurul Huda', 'Nurul Ain', 'Ramesh', 'Mohd Hafiz',
    'Zulfaqar', 'Fatimah', 'Lim Chee Seng', 'Devi', 'Ahmad Faizal', 'Edwin Soo',
    'Tan Siew Ling', 'Priya Subramaniam'
  ];
  for (int i = 0; i < lines.length; i++) {
    for (final name in searchNames) {
      if (lines[i].toLowerCase().contains(name.toLowerCase())) {
        print('Line ${i+1}: ${lines[i].trim()}');
        // print next 4 lines
        for (int j = 1; j <= 5 && i + j < lines.length; j++) {
          print('   +${j}: ${lines[i+j].trim()}');
        }
        break;
      }
    }
  }
}
