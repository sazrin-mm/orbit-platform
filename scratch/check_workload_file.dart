import 'dart:io';

void main() {
  final dir = Directory('C:/Users/OUM/ORBIT-Development/orbit-platform/lib');
  for (final file in dir.listSync(recursive: true, followLinks: false)) {
    if (file is File && file.path.endsWith('.dart')) {
      try {
        final content = file.readAsStringSync();
        if (content.contains('Team Workload & Assignment Centre') || content.contains('team_workload')) {
          print('${file.path}:');
          final lines = content.split('\n');
          for (var i = 0; i < lines.length; i++) {
            if (lines[i].contains('Team Workload & Assignment Centre') || lines[i].contains('team_workload')) {
              print('  ${i + 1}: ${lines[i].trim()}');
            }
          }
        }
      } catch (e) {}
    }
  }
}
