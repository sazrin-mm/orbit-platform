import 'dart:io';

void main() {
  final file = File(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib\features\applications\data\mock_applications_data.dart');
  final lines = file.readAsLinesSync();
  final searchNames = [
    'Mohd Faiz', 'Nurul Huda', 'Harun bin Mat', 'Nurul Ain', 'Ramesh', 'Mohd Hafiz',
    'Zulfaqar', 'Fatimah', 'Lim Chee Seng', 'Devi', 'Ahmad Faizal', 'Edwin Soo',
    'Tan Siew Ling', 'Priya Subramaniam', 'David Tan', 'Siti Sarah'
  ];
  for (int i = 0; i < lines.length; i++) {
    for (final name in searchNames) {
      if (lines[i].toLowerCase().contains(name.toLowerCase())) {
        print('Line ${i+1}: ${lines[i].trim()}');
        break;
      }
    }
  }
}
