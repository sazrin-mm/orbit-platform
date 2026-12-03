import 'dart:io';

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib');
  final searchNames = [
    'Mohd Faiz', 'Nurul Huda', 'Harun bin Mat', 'Nurul Ain', 'Ramesh A/L',
    'Mohd Hafiz', 'Zulfaqar', 'Fatimah', 'Lim Chee Seng', 'Devi a/p', 'Ahmad Faizal',
    'Edwin Soo', 'Tan Siew Ling', 'Priya Subramaniam'
  ];
  for (final file in dir.listSync(recursive: true)) {
    if (file is File && file.path.endsWith('.dart')) {
      final content = file.readAsStringSync();
      for (final name in searchNames) {
        if (content.toLowerCase().contains(name.toLowerCase())) {
          print('${file.path} contains $name');
        }
      }
    }
  }
}
