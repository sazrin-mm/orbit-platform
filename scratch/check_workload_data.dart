import 'dart:io';

void main() {
  final dir = Directory('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/workload');
  for (final file in dir.listSync(recursive: true, followLinks: false)) {
    if (file is File && file.path.endsWith('.dart')) {
      final content = file.readAsStringSync();
      if (content.contains('Prototype Staff A') || content.contains('staffWorkloads') || content.contains('StaffWorkload')) {
        print('${file.path}:');
        final lines = content.split('\n');
        for (var i = 0; i < lines.length; i++) {
          if (lines[i].contains('Prototype Staff A') || lines[i].contains('staffWorkloads')) {
            print('  ${i + 1}: ${lines[i].trim()}');
          }
        }
      }
    }
  }
}
