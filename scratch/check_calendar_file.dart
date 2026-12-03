import 'dart:io';

void main() {
  final file = File('C:/Users/OUM/ORBIT-Development/orbit-platform/lib/features/schedule_deadlines/views/schedule_deadlines_view.dart');
  final lines = file.readAsLinesSync();
  print('Total lines in schedule_deadlines_view.dart: ${lines.length}');
  for (var i = 0; i < 70; i++) {
    print('${i + 1}: ${lines[i]}');
  }
}
