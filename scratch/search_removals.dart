import 'dart:io';

void main() {
  final dir = Directory(r'C:\Users\OUM\ORBIT-Development\orbit-platform\lib');
  final names = ['Tan Sri Wan Ahmad', 'Chong Kar Wai', 'Faridah binti Ali', 'Faridah Binti Ali'];
  for (final file in dir.listSync(recursive: true)) {
    if (file is File && file.path.endsWith('.dart')) {
      final content = file.readAsStringSync();
      for (final name in names) {
        if (content.contains(name)) {
          print('${file.path} contains $name');
        }
      }
    }
  }
}
